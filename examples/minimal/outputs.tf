output "role_arn" {
  description = "ARN of the GitHub Actions role. Use this as role-to-assume in the aws-actions/configure-aws-credentials step."
  value       = module.github_oidc_role.role_arn
}
