# Cloud SQL for PostgreSQL with a public IP and no authorised networks: only clients
# that go through a Cloud SQL connector or the Auth Proxy (IAM-checked) can connect.
#
# Passwords are generated per apply as ephemeral values and written only to write-only
# attributes (Cloud SQL, Secret Manager), so they never reach the Terraform state.
# They are sent only when password_version changes.

resource "random_id" "suffix" {
  byte_length = 2
}

locals {
  instance_name = "${var.name}-${random_id.suffix.hex}"
  # Secret IDs stay stable across instance re-creation, so consumers can refer to them.
  password_secrets = merge(
    { postgres = "${var.name}-postgres-password" },
    { for role in var.sql_roles : role => "${var.name}-${replace(role, "_", "-")}-password" },
  )
}

ephemeral "random_password" "this" {
  for_each = local.password_secrets

  length  = 32
  special = false # safe in URLs, shells and psql variables without quoting
}

resource "google_sql_database_instance" "this" {
  project          = var.project_id
  name             = local.instance_name
  region           = var.region
  database_version = var.database_version

  root_password_wo         = ephemeral.random_password.this["postgres"].result
  root_password_wo_version = var.password_version

  deletion_protection = var.deletion_protection

  settings {
    edition           = "ENTERPRISE" # Enterprise Plus has no shared-core tiers
    tier              = var.tier
    availability_type = var.availability_type
    disk_type         = "PD_SSD"
    disk_size         = var.disk_size_gb
    disk_autoresize   = true

    deletion_protection_enabled = var.deletion_protection

    ip_configuration {
      ipv4_enabled = true
      ssl_mode     = "ENCRYPTED_ONLY"
    }

    backup_configuration {
      enabled                        = var.backups_enabled
      point_in_time_recovery_enabled = var.backups_enabled
      start_time                     = "02:00"
    }

    user_labels = var.labels
  }

  lifecycle {
    # The instance is stopped and started outside Terraform to save cost:
    #   gcloud sql instances patch <name> --activation-policy=NEVER|ALWAYS
    ignore_changes = [settings[0].activation_policy]
  }
}

resource "google_sql_database" "this" {
  for_each = var.databases

  project  = var.project_id
  instance = google_sql_database_instance.this.name
  name     = each.value

  # Postgres refuses to drop a database with open connections or objects owned by other
  # roles; deleting the instance removes it anyway.
  deletion_policy = "ABANDON"
}

resource "google_secret_manager_secret" "password" {
  for_each = local.password_secrets

  project   = var.project_id
  secret_id = each.value
  labels    = var.labels

  replication {
    user_managed {
      replicas {
        location = var.region
      }
    }
  }
}

resource "google_secret_manager_secret_version" "password" {
  for_each = local.password_secrets

  secret                 = google_secret_manager_secret.password[each.key].id
  secret_data_wo         = ephemeral.random_password.this[each.key].result
  secret_data_wo_version = var.password_version

  # On rotation, services still pinned to the old version keep starting until they move on.
  lifecycle {
    create_before_destroy = true
  }
}
