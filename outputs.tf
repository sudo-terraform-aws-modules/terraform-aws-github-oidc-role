output "role_arn" {
  description = "ARN of the IAM role that GitHub Actions workflows assume. Pass this to the aws-actions/configure-aws-credentials action as role-to-assume."
  value       = var.create ? aws_iam_role.this[0].arn : null
}

output "role_name" {
  description = "Name of the IAM role."
  value       = var.create ? aws_iam_role.this[0].name : null
}

output "role_id" {
  description = "Stable, unique identifier of the IAM role. Use this when writing resource policies that need to grant access to this specific role."
  value       = var.create ? aws_iam_role.this[0].unique_id : null
}

output "oidc_provider_arn" {
  description = "ARN of the GitHub OIDC provider used by this role. Returns the newly created provider ARN when oidc_provider.create = true, the supplied oidc_provider.arn otherwise. Useful for sharing the same provider across other roles built with this module."
  value       = var.create ? local.provider_arn : null
}

output "trust_policy_json" {
  description = "Rendered IAM trust policy JSON for the role. Useful for debugging and for printing the assumed subjects in CI logs."
  value       = var.create ? data.aws_iam_policy_document.trust[0].json : null
}
