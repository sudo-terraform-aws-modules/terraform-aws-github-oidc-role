output "role_arn" {
  description = "ARN of the GitHub Actions role."
  value       = module.github_oidc_role.role_arn
}

output "oidc_provider_arn" {
  description = "ARN of the newly created GitHub OIDC provider. Share this ARN with other github-oidc-role modules in the same account to avoid building duplicate providers."
  value       = module.github_oidc_role.oidc_provider_arn
}

output "trust_policy_json" {
  description = "Rendered trust policy JSON, useful for debugging allowed subjects."
  value       = module.github_oidc_role.trust_policy_json
}
