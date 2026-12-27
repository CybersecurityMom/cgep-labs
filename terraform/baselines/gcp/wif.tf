# Keyless, repository-scoped identity federation.
locals {
  # GitHub immutable OIDC subjects include the owner and repository IDs.
  github_oidc_subject = "repo:${split("/", var.github_repo)[0]}@${var.github_owner_id}/${split("/", var.github_repo)[1]}@${var.github_repo_id}"
}

resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = "cgep-lab54-github"
  display_name              = "CGE-P Lab 5.4 GitHub Actions"
}

resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  display_name                       = "CGE-P workflow OIDC"

  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.repository"    = "assertion.repository"
    "attribute.repository_id" = "assertion.repository_id"
    "attribute.owner_id"      = "assertion.repository_owner_id"
  }

  # Require the intended repository, immutable numeric IDs, workflow, and event.
  attribute_condition = join(" && ", [
    "assertion.repository == \"${var.github_repo}\"",
    "assertion.repository_id == \"${var.github_repo_id}\"",
    "assertion.repository_owner_id == \"${var.github_owner_id}\"",
    "assertion.workflow_ref.startsWith(\"${var.github_repo}/.github/workflows/gcp-wif-demo.yml@\")",
    "((assertion.event_name == \"pull_request\" && assertion.sub == \"${local.github_oidc_subject}:pull_request\") || (assertion.event_name == \"workflow_dispatch\" && assertion.ref == \"refs/heads/main\" && assertion.sub == \"${local.github_oidc_subject}:ref:refs/heads/main\"))"
  ])

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account" "gha" {
  account_id   = "cgep-grc-gate-sa"
  display_name = "CGE-P GRC gate (read-only)"
}

resource "google_project_iam_member" "gha_viewer" {
  project = var.gcp_project
  role    = "roles/viewer"
  member  = "serviceAccount:${google_service_account.gha.email}"
}

resource "google_service_account_iam_member" "wif_user" {
  service_account_id = google_service_account.gha.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository_id/${var.github_repo_id}"
}

output "wif_service_account_email" {
  value       = google_service_account.gha.email
  description = "Dedicated service account used by the identity demonstration."
}

output "workload_identity_provider" {
  value       = google_iam_workload_identity_pool_provider.github.name
  description = "Full provider resource name for GitHub Actions authentication."
}
