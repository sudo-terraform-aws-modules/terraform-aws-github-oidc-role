module "github_oidc_role" {
  source = "../.."

  role_name = "example-github-actions"

  oidc_provider = {
    create = false
    arn    = "arn:aws:iam::111111111111:oidc-provider/token.actions.githubusercontent.com"
  }

  github_subjects = [
    "repo:your-org/your-repo:ref:refs/heads/main",
  ]

  managed_policy_arns = [
    "arn:aws:iam::aws:policy/ReadOnlyAccess",
  ]

  tags = {
    ManagedBy = "terraform"
  }
}
