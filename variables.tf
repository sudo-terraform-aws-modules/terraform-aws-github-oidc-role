variable "create" {
  type        = bool
  default     = true
  nullable    = false
  description = "Whether to create the IAM role and its attached policies. Set to false to suppress all resource creation without removing the module block."
}

variable "role_name" {
  type        = string
  nullable    = false
  description = "Name of the IAM role that GitHub Actions workflows will assume. Must be 1-64 characters and match the IAM role name character set (alphanumerics plus + = , . @ _ -)."

  validation {
    condition     = length(var.role_name) >= 1 && length(var.role_name) <= 64
    error_message = "role_name must be between 1 and 64 characters. Shorten or lengthen the value you passed."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9+=,.@_-]+$", var.role_name))
    error_message = "role_name may only contain alphanumerics and the characters + = , . @ _ -. Remove any other characters (for example, forward slashes or spaces)."
  }
}

variable "role_path" {
  type        = string
  default     = "/"
  nullable    = false
  description = "Path for the IAM role. Must begin and end with a forward slash. Defaults to \"/\"."

  validation {
    condition     = can(regex("^/([a-zA-Z0-9+=,.@_-]+/)*$", var.role_path))
    error_message = "role_path must begin and end with \"/\" and may only contain alphanumerics plus + = , . @ _ -. Example: \"/service-roles/\"."
  }
}

variable "description" {
  type        = string
  default     = null
  description = "Description for the IAM role, shown in the IAM console. Set to null to omit."
}

variable "oidc_provider" {
  type = object({
    create      = optional(bool, false)
    arn         = optional(string, null)
    thumbprints = optional(list(string), [])
  })
  default     = {}
  nullable    = false
  description = <<-EOT
    GitHub OIDC provider wiring. Fields:
      - create: Whether this module should create the aws_iam_openid_connect_provider resource for token.actions.githubusercontent.com. Only one OIDC provider per URL is allowed per AWS account, so most callers share a single provider across roles; set create = true only when bootstrapping the first role in a fresh account.
      - arn: ARN of an existing GitHub OIDC provider in this account. Required when create = false. Ignored when create = true.
      - thumbprints: Optional server certificate thumbprint list for the OIDC provider. When empty, AWS validates the OIDC endpoint automatically (supported since 2023) and no thumbprint is required. Set only when pinning to a specific certificate is needed.
  EOT
}

variable "github_subjects" {
  type        = list(string)
  nullable    = false
  description = <<-EOT
    List of GitHub OIDC subject patterns that may assume this role. Each entry is matched against the token.actions.githubusercontent.com:sub claim using StringLike (so * and ? wildcards work inside a repo scope).

    Accepted patterns:
      - repo:ORG/REPO:ref:refs/heads/BRANCH          (branch push)
      - repo:ORG/REPO:ref:refs/tags/TAG              (tag push)
      - repo:ORG/REPO:environment:ENV_NAME           (deploy to a GitHub Environment)
      - repo:ORG/REPO:pull_request                   (pull request workflows)

    A bare "*" or any subject that does not pin at least ORG/REPO is rejected, because it would allow any GitHub repository in any organisation to assume this role.
  EOT

  validation {
    condition     = length(var.github_subjects) >= 1
    error_message = "github_subjects must contain at least one subject. Add an entry such as \"repo:your-org/your-repo:ref:refs/heads/main\"."
  }

  validation {
    condition     = alltrue([for s in var.github_subjects : s != "*" && s != "repo:*"])
    error_message = "github_subjects must not contain a bare \"*\" or \"repo:*\". Pin every subject to a specific ORG/REPO, for example \"repo:your-org/your-repo:ref:refs/heads/main\"."
  }

  validation {
    condition = alltrue([
      for s in var.github_subjects : can(regex("^repo:[^/*]+/[^/:]+:(ref:refs/(heads|tags)/.+|environment:[^:]+|pull_request)$", s))
    ])
    error_message = "Each github_subjects entry must match repo:ORG/REPO:(ref:refs/heads/BRANCH|ref:refs/tags/TAG|environment:ENV|pull_request). ORG and REPO must be concrete values (no wildcards), while wildcards inside BRANCH or TAG are allowed (for example refs/heads/feature/*)."
  }
}

variable "managed_policy_arns" {
  type        = set(string)
  default     = []
  nullable    = false
  description = "Set of AWS managed or customer managed IAM policy ARNs to attach to the role. Each ARN gets its own aws_iam_role_policy_attachment so attachments can be added or removed without replacing the role."
}

variable "inline_policies" {
  type        = map(string)
  default     = {}
  nullable    = false
  description = "Map of inline IAM policies to attach to the role. The map key becomes the policy name (1-128 chars, [a-zA-Z0-9+=,.@_-]) and the value must be a valid IAM policy JSON document (use jsonencode or data.aws_iam_policy_document)."

  validation {
    condition = alltrue([
      for k in keys(var.inline_policies) : can(regex("^[a-zA-Z0-9+=,.@_-]{1,128}$", k))
    ])
    error_message = "Each inline_policies key becomes the IAM policy name and must be 1-128 characters of alphanumerics plus + = , . @ _ -. Rename any key that contains other characters."
  }

  validation {
    condition = alltrue([
      for v in values(var.inline_policies) : can(jsondecode(v))
    ])
    error_message = "Each inline_policies value must be a valid JSON string. Wrap your policy in jsonencode({...}) or use data.aws_iam_policy_document.*.json."
  }
}

variable "permissions_boundary" {
  type        = string
  default     = null
  description = "ARN of an IAM policy to use as the permissions boundary for this role. Set to null to omit a boundary. Recommended in multi-account environments where a central team enforces maximum permissions."
}

variable "max_session_duration" {
  type        = number
  default     = 3600
  nullable    = false
  description = "Maximum session duration (in seconds) when the role is assumed. Must be between 900 (15 minutes) and 43200 (12 hours). Default is 3600 (1 hour); only raise it when a workflow genuinely needs a longer session."

  validation {
    condition     = var.max_session_duration >= 900 && var.max_session_duration <= 43200
    error_message = "max_session_duration must be between 900 (15 minutes) and 43200 (12 hours) seconds. Pick a value in that range."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  nullable    = false
  description = "Tags applied to the IAM role and, when created, the OIDC provider."
}
