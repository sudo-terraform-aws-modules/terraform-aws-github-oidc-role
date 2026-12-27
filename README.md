<!-- prettier-ignore-start -->
# terraform-aws-github-oidc-role

| [![Terraform CI](https://github.com/sudo-terraform-aws-modules/terraform-aws-github-oidc-role/actions/workflows/main.yml/badge.svg)](https://github.com/sudo-terraform-aws-modules/terraform-aws-github-oidc-role/actions/workflows/main.yml) | [![Terraform](https://img.shields.io/badge/terraform-%3E%3D1.6-7B42BC?logo=terraform)](versions.tf) | [![AWS provider](https://img.shields.io/badge/aws%20provider-%3E%3D6.0-FF9900)](versions.tf) | [![License](https://img.shields.io/github/license/sudo-terraform-aws-modules/terraform-aws-github-oidc-role)](LICENSE) |
| --- | --- | --- | --- |

<img width="600" alt="SUDO x AWS" src="https://github.com/user-attachments/assets/f7044ff9-afce-4811-91c6-2f3c95635abb" />

Terraform module that creates an IAM role GitHub Actions workflows can assume through OIDC, together with (optionally) the `token.actions.githubusercontent.com` OpenID Connect provider.

The trust policy pins `token.actions.githubusercontent.com:aud` to `sts.amazonaws.com` and pins `token.actions.githubusercontent.com:sub` to the exact list of repository, branch, tag, environment and pull-request subjects you supply. A bare `*`, a `repo:*` prefix, or any subject that does not pin both the GitHub organisation and the repository is rejected at plan time.

## Usage

```hcl
module "github_oidc_role" {
  source  = "sudo-terraform-aws-modules/github-oidc-role/aws"
  version = "1.0.0"

  role_name = "my-app-github-actions"

  # Reuse the shared OIDC provider in this account (recommended)
  oidc_provider = {
    create = false
    arn    = "arn:aws:iam::111111111111:oidc-provider/token.actions.githubusercontent.com"
  }

  github_subjects = [
    "repo:my-org/my-app:ref:refs/heads/main",
    "repo:my-org/my-app:environment:production",
  ]

  managed_policy_arns = [
    "arn:aws:iam::aws:policy/ReadOnlyAccess",
  ]
}
```

See [examples/minimal](examples/minimal) and [examples/complete](examples/complete).

## Things to know before you apply

- **One OIDC provider per account.** AWS allows only one IAM OIDC provider per issuer URL per account. The first role you build in a fresh account should set `oidc_provider.create = true`; every subsequent role in the same account should set `oidc_provider.create = false` and pass the existing provider ARN. The complete example shows how to export the provider ARN for sharing.
- **Subjects are matched with `StringLike`.** You can use GitHub-style wildcards inside a repo scope, for example `repo:my-org/my-app:ref:refs/heads/feature/*`. You cannot wildcard the organisation or repository itself; the module rejects that at plan time.
- **Session duration defaults to 1 hour.** Only raise `max_session_duration` when a workflow genuinely needs a longer session (long tests, large uploads). The AWS maximum is 12 hours.
- **Permissions boundary is strongly recommended in regulated accounts.** The `permissions_boundary` input accepts an IAM policy ARN that will cap the role's effective permissions regardless of what you attach.

<!-- prettier-ignore-end -->

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
