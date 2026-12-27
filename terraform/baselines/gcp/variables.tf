variable "gcp_project" {
  type        = string
  description = "Existing, authorized GCP lab project ID."
}

variable "github_repo" {
  type        = string
  description = "Repository permitted to request the lab WIF identity."
  default     = "CybersecurityMom/cgep-labs"
}

variable "github_repo_id" {
  type        = string
  description = "Immutable GitHub repository ID."
  default     = "1502495071"
}

variable "github_owner_id" {
  type        = string
  description = "Immutable GitHub repository owner ID."
  default     = "185515498"
}

variable "enable_org_policy" {
  type        = bool
  default     = false
  description = "Enable only after confirming an Organization and appropriate authorization."
}
