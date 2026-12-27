# AU-2 / AU-12: explicitly configure Data Access auditing for three services.
# Each google_project_iam_audit_config is authoritative for its named service.
# Check for existing configurations before applying to an isolated lab project.
locals {
  audited_services = toset([
    "storage.googleapis.com",
    "cloudkms.googleapis.com",
    "iam.googleapis.com"
  ])
}

resource "google_project_iam_audit_config" "data_access" {
  for_each = local.audited_services
  project  = var.gcp_project
  service  = each.value

  audit_log_config {
    log_type = "ADMIN_READ"
  }

  audit_log_config {
    log_type = "DATA_READ"
  }

  audit_log_config {
    log_type = "DATA_WRITE"
  }
}
