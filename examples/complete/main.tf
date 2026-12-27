data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "artifact_bucket_access" {
  statement {
    sid    = "ReadWriteArtifacts"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
      "s3:ListBucket",
    ]
    resources = [
      "arn:aws:s3:::example-ci-artifacts",
      "arn:aws:s3:::example-ci-artifacts/*",
    ]
  }
}

module "github_oidc_role" {
  source = "../.."

  role_name   = "example-github-actions-complete"
  description = "Role assumed by GitHub Actions workflows in example-org/example-repo."

  oidc_provider = {
    create = true
  }

  github_subjects = [
    "repo:example-org/example-repo:ref:refs/heads/main",
    "repo:example-org/example-repo:environment:production",
    "repo:example-org/example-repo:pull_request",
  ]

  managed_policy_arns = [
    "arn:aws:iam::aws:policy/ReadOnlyAccess",
    "arn:aws:iam::aws:policy/AmazonSSMReadOnlyAccess",
  ]

  inline_policies = {
    artifact-bucket = data.aws_iam_policy_document.artifact_bucket_access.json
  }

  permissions_boundary = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/example-permissions-boundary"

  max_session_duration = 7200

  tags = {
    ManagedBy = "terraform"
    Owner     = "platform"
  }
}
