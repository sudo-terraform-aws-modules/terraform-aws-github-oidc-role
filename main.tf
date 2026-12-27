locals {
  provider_arn = var.oidc_provider.create ? (
    length(aws_iam_openid_connect_provider.this) > 0 ? aws_iam_openid_connect_provider.this[0].arn : null
  ) : var.oidc_provider.arn
}

resource "aws_iam_openid_connect_provider" "this" {
  count = var.create && var.oidc_provider.create ? 1 : 0

  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = var.oidc_provider.thumbprints

  tags = var.tags

  lifecycle {
    precondition {
      condition     = !var.oidc_provider.create || var.oidc_provider.arn == null
      error_message = "oidc_provider.create = true builds a new provider, so oidc_provider.arn must be null. Pick one: either create a provider here or supply an existing provider ARN, not both."
    }
  }
}

data "aws_iam_policy_document" "trust" {
  count = var.create ? 1 : 0

  statement {
    sid     = "GitHubActionsAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = var.github_subjects
    }
  }

  lifecycle {
    precondition {
      condition     = var.oidc_provider.create || var.oidc_provider.arn != null
      error_message = "oidc_provider.create = false requires an existing provider ARN. Set oidc_provider.arn to the ARN of the GitHub OIDC provider in this account, or set oidc_provider.create = true to build one."
    }
  }
}

resource "aws_iam_role" "this" {
  count = var.create ? 1 : 0

  name                 = var.role_name
  path                 = var.role_path
  description          = var.description
  assume_role_policy   = data.aws_iam_policy_document.trust[0].json
  max_session_duration = var.max_session_duration
  permissions_boundary = var.permissions_boundary

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "this" {
  for_each = var.create ? var.managed_policy_arns : toset([])

  role       = aws_iam_role.this[0].name
  policy_arn = each.value
}

resource "aws_iam_role_policy" "this" {
  for_each = var.create ? var.inline_policies : {}

  name   = each.key
  role   = aws_iam_role.this[0].id
  policy = each.value
}
