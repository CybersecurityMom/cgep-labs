# Optional preventive controls. Standalone projects run with count = 0.
resource "google_org_policy_policy" "uniform_bucket_access" {
  count  = var.enable_org_policy ? 1 : 0
  name   = "projects/${data.google_project.current.number}/policies/storage.uniformBucketLevelAccess"
  parent = "projects/${data.google_project.current.number}"

  spec {
    rules {
      enforce = "TRUE"
    }
  }
}

resource "google_org_policy_policy" "disable_sa_keys" {
  count  = var.enable_org_policy ? 1 : 0
  name   = "projects/${data.google_project.current.number}/policies/iam.disableServiceAccountKeyCreation"
  parent = "projects/${data.google_project.current.number}"

  spec {
    rules {
      enforce = "TRUE"
    }
  }
}

resource "google_org_policy_policy" "require_oslogin" {
  count  = var.enable_org_policy ? 1 : 0
  name   = "projects/${data.google_project.current.number}/policies/compute.requireOsLogin"
  parent = "projects/${data.google_project.current.number}"

  spec {
    rules {
      enforce = "TRUE"
    }
  }
}
