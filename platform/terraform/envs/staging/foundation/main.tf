# Foundation: long-lived resources the services stand on. Applied before the
# database import, because the Toolbox cannot start until the database is loaded.
# The services stack reads the outputs of this one from its state.

# Agent images: <registry>/<agent name>:<tag>.
resource "google_artifact_registry_repository" "agents" {
  location      = var.region
  repository_id = "agents"
  format        = "DOCKER"
  description   = "Agent container images; image name = agent name."

  cleanup_policy_dry_run = false

  # Keep the 10 newest versions of every image; delete the rest after 30 days.
  cleanup_policies {
    id     = "keep-recent"
    action = "KEEP"
    most_recent_versions {
      keep_count = 10
    }
  }

  cleanup_policies {
    id     = "delete-old"
    action = "DELETE"
    condition {
      older_than = "2592000s"
    }
  }
}

module "cloudsql" {
  source = "../../../modules/cloudsql"

  project_id          = var.project_id
  region              = var.region
  name                = "aw-db"
  tier                = var.db_tier
  backups_enabled     = var.db_backups_enabled
  deletion_protection = var.deletion_protection
  password_version    = var.db_password_version

  databases = ["adventureworks"]
  # Created by db/init/03_roles.sql; the module only issues its password.
  sql_roles = ["toolbox_reader"]

  labels = {
    env        = var.environment
    managed-by = "terraform"
  }
}

# Dumps to import with `gcloud sql import`; read by the instance's own service account.
resource "google_storage_bucket" "db_imports" {
  name     = "${var.project_id}-db-imports"
  location = var.region

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = !var.deletion_protection
}

resource "google_storage_bucket_iam_member" "db_imports_cloudsql" {
  bucket = google_storage_bucket.db_imports.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${module.cloudsql.service_account_email}"
}
