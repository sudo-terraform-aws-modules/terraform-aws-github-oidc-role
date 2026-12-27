mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  role_name = "example-github-actions"

  oidc_provider = {
    create = false
    arn    = "arn:aws:iam::111111111111:oidc-provider/token.actions.githubusercontent.com"
  }

  github_subjects = [
    "repo:example-org/example-repo:ref:refs/heads/main",
  ]
}

run "defaults_build_role" {
  command = plan

  assert {
    condition     = length(aws_iam_role.this) == 1
    error_message = "Defaults should create exactly one IAM role."
  }

  assert {
    condition     = length(aws_iam_openid_connect_provider.this) == 0
    error_message = "With oidc_provider.create = false, no OIDC provider should be created."
  }

  assert {
    condition     = aws_iam_role.this[0].max_session_duration == 3600
    error_message = "max_session_duration must default to 3600 seconds (1 hour)."
  }
}

run "creates_provider_when_requested" {
  command = plan

  variables {
    oidc_provider = {
      create = true
    }
  }

  assert {
    condition     = length(aws_iam_openid_connect_provider.this) == 1
    error_message = "oidc_provider.create = true must create the OIDC provider."
  }

  assert {
    condition     = aws_iam_openid_connect_provider.this[0].url == "https://token.actions.githubusercontent.com"
    error_message = "OIDC provider URL must be the GitHub Actions token issuer."
  }

  assert {
    condition     = contains(aws_iam_openid_connect_provider.this[0].client_id_list, "sts.amazonaws.com")
    error_message = "OIDC provider client_id_list must include sts.amazonaws.com."
  }
}

run "rejects_wildcard_subject" {
  command = plan

  variables {
    github_subjects = ["*"]
  }

  expect_failures = [var.github_subjects]
}

run "rejects_repo_wildcard_subject" {
  command = plan

  variables {
    github_subjects = ["repo:*"]
  }

  expect_failures = [var.github_subjects]
}

run "rejects_bad_subject_format" {
  command = plan

  variables {
    github_subjects = ["repo:example-org/example-repo"]
  }

  expect_failures = [var.github_subjects]
}

run "rejects_wildcard_org" {
  command = plan

  variables {
    github_subjects = ["repo:*/example-repo:ref:refs/heads/main"]
  }

  expect_failures = [var.github_subjects]
}

run "rejects_empty_subjects" {
  command = plan

  variables {
    github_subjects = []
  }

  expect_failures = [var.github_subjects]
}

run "rejects_oidc_create_false_without_arn" {
  command = plan

  variables {
    oidc_provider = {
      create = false
      arn    = null
    }
  }

  expect_failures = [data.aws_iam_policy_document.trust]
}

run "rejects_bad_role_name_regex" {
  command = plan

  variables {
    role_name = "bad name with spaces"
  }

  expect_failures = [var.role_name]
}

run "rejects_too_long_role_name" {
  command = plan

  variables {
    role_name = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  }

  expect_failures = [var.role_name]
}

run "rejects_session_duration_too_high" {
  command = plan

  variables {
    max_session_duration = 50000
  }

  expect_failures = [var.max_session_duration]
}

run "rejects_session_duration_too_low" {
  command = plan

  variables {
    max_session_duration = 300
  }

  expect_failures = [var.max_session_duration]
}

run "rejects_invalid_role_path" {
  command = plan

  variables {
    role_path = "no-slashes"
  }

  expect_failures = [var.role_path]
}

run "rejects_bad_inline_policy_name" {
  command = plan

  variables {
    inline_policies = {
      "bad name" = jsonencode({ Version = "2012-10-17", Statement = [] })
    }
  }

  expect_failures = [var.inline_policies]
}

run "rejects_bad_inline_policy_json" {
  command = plan

  variables {
    inline_policies = {
      "artifact" = "{this is not json"
    }
  }

  expect_failures = [var.inline_policies]
}

run "managed_policies_attach" {
  command = plan

  variables {
    managed_policy_arns = [
      "arn:aws:iam::aws:policy/ReadOnlyAccess",
      "arn:aws:iam::aws:policy/AmazonSSMReadOnlyAccess",
    ]
  }

  assert {
    condition     = length(aws_iam_role_policy_attachment.this) == 2
    error_message = "Two managed policy ARNs must result in two attachments."
  }
}

run "inline_policies_create" {
  command = plan

  variables {
    inline_policies = {
      artifact = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Effect   = "Allow"
          Action   = "s3:GetObject"
          Resource = "arn:aws:s3:::example/*"
        }]
      })
    }
  }

  assert {
    condition     = length(aws_iam_role_policy.this) == 1
    error_message = "One inline policy entry must create one aws_iam_role_policy."
  }

  assert {
    condition     = aws_iam_role_policy.this["artifact"].name == "artifact"
    error_message = "Inline policy name must come from the map key."
  }
}

run "environment_subject_accepted" {
  command = plan

  variables {
    github_subjects = [
      "repo:example-org/example-repo:environment:production",
      "repo:example-org/example-repo:pull_request",
    ]
  }

  assert {
    condition     = length(aws_iam_role.this) == 1
    error_message = "Environment and pull_request subjects must be accepted."
  }
}

run "create_false_no_resources" {
  command = plan

  variables {
    create = false
  }

  assert {
    condition     = length(aws_iam_role.this) == 0
    error_message = "create = false must suppress role creation."
  }

  assert {
    condition     = length(aws_iam_role_policy_attachment.this) == 0
    error_message = "create = false must suppress managed policy attachments."
  }

  assert {
    condition     = length(aws_iam_role_policy.this) == 0
    error_message = "create = false must suppress inline policies."
  }

  assert {
    condition     = length(aws_iam_openid_connect_provider.this) == 0
    error_message = "create = false must suppress OIDC provider creation."
  }
}
