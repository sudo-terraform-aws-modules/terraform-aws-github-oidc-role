# Changelog

All notable changes to this module are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the module uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - 2026-12-27

### Added

- Initial release of `terraform-aws-github-oidc-role`.
- Create an IAM role that GitHub Actions workflows can assume through OIDC, with a trust policy that pins `token.actions.githubusercontent.com:aud = sts.amazonaws.com` and `token.actions.githubusercontent.com:sub` to the subjects you supply.
- Optional creation of the `aws_iam_openid_connect_provider` for `token.actions.githubusercontent.com`, with the ability to reuse an existing provider across roles by passing its ARN.
- Managed policy attachments via a `for_each`-driven `aws_iam_role_policy_attachment` set, so attachments can be added or removed without replacing the role.
- Inline policies via a `for_each`-driven map of policy names to JSON documents.
- Permissions boundary support.
- Configurable maximum session duration (default 3600 seconds / 1 hour).

### Security

- Reject bare `*` and any subject that does not pin `ORG/REPO`. A GitHub OIDC trust policy whose subject condition matches `*` can be assumed by any GitHub repository in any organisation, so this module refuses to build one.
- Reject subjects that do not match the known GitHub claim shapes: `repo:ORG/REPO:ref:refs/heads/BRANCH`, `repo:ORG/REPO:ref:refs/tags/TAG`, `repo:ORG/REPO:environment:ENV`, `repo:ORG/REPO:pull_request`.
- Default `max_session_duration` set to 3600 seconds (1 hour). Longer sessions require an explicit caller override.
- Use `aws_iam_role_policy_attachment` and `aws_iam_role_policy` instead of the exclusive `managed_policy_arns` / `inline_policy` arguments on `aws_iam_role`, so that attachments can be managed alongside other automation without drift.

[1.0.0]: https://github.com/sudo-terraform-aws-modules/terraform-aws-github-oidc-role/releases/tag/v1.0.0
