# MCP Toolbox for Databases as a private Cloud Run service (IAM-only access).
#
# The YAML config is not secret, but Secret Manager is how Cloud Run mounts a file.
# Each config change creates a new secret version, which the service pins, so every
# change rolls out as a new revision.

locals {
  config_path = "/config/tools.yaml"
  config      = join("\n---\n", [for f in var.config_files : trimspace(file(f))])
  labels      = merge(var.labels, { component = "toolbox" })

  project_roles = toset([
    "roles/cloudsql.client", # Cloud SQL connector
    "roles/logging.logWriter",
    "roles/cloudtrace.agent",
    "roles/monitoring.metricWriter",
  ])
}

resource "google_service_account" "this" {
  project      = var.project_id
  account_id   = "${var.name}-sa"
  display_name = "MCP Toolbox: ${var.name}"
}

resource "google_project_iam_member" "this" {
  for_each = local.project_roles

  project = var.project_id
  role    = each.value
  member  = google_service_account.this.member
}

resource "google_secret_manager_secret" "config" {
  project   = var.project_id
  secret_id = "${var.name}-config"
  labels    = local.labels

  replication {
    user_managed {
      replicas {
        location = var.region
      }
    }
  }
}

resource "google_secret_manager_secret_version" "config" {
  secret      = google_secret_manager_secret.config.id
  secret_data = local.config

  # The running revision keeps reading the old version until the new one is deployed.
  lifecycle {
    create_before_destroy = true
  }
}

resource "google_secret_manager_secret_iam_member" "access" {
  for_each = merge(
    { for name, s in var.secret_env : name => s.secret },
    { _config = google_secret_manager_secret.config.secret_id },
  )

  project   = var.project_id
  secret_id = each.value
  role      = "roles/secretmanager.secretAccessor"
  member    = google_service_account.this.member
}

resource "google_cloud_run_v2_service" "this" {
  project             = var.project_id
  name                = var.name
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL" # reachable from agents and the proxy, but only with IAM
  deletion_protection = var.deletion_protection
  labels              = local.labels

  template {
    service_account = google_service_account.this.email
    timeout         = "60s" # tool queries are cut at 30s by toolbox_reader's statement_timeout
    labels          = local.labels

    scaling {
      min_instance_count = 0
      max_instance_count = var.max_instances
    }

    volumes {
      name = "config"
      secret {
        secret = google_secret_manager_secret.config.secret_id
        items {
          version = google_secret_manager_secret_version.config.version
          path    = basename(local.config_path)
        }
      }
    }

    containers {
      image = var.image
      args = [
        "--config=${local.config_path}",
        "--address=0.0.0.0",
        "--port=8080",
        "--logging-format=JSON",
      ]

      ports {
        container_port = 8080
      }

      resources {
        limits = {
          cpu    = var.cpu
          memory = var.memory
        }
        cpu_idle          = true # CPU billed only while handling requests
        startup_cpu_boost = true
      }

      volume_mounts {
        name       = "config"
        mount_path = dirname(local.config_path)
      }

      dynamic "env" {
        for_each = var.env
        content {
          name  = env.key
          value = env.value
        }
      }

      dynamic "env" {
        for_each = var.secret_env
        content {
          name = env.key
          value_source {
            secret_key_ref {
              secret  = env.value.secret
              version = env.value.version
            }
          }
        }
      }
    }
  }

  # Toolbox connects to the database at startup, so access must exist before the first revision.
  depends_on = [
    google_project_iam_member.this,
    google_secret_manager_secret_iam_member.access,
  ]
}

resource "google_cloud_run_v2_service_iam_member" "invoker" {
  for_each = toset(var.invoker_members)

  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.this.name
  role     = "roles/run.invoker"
  member   = each.value
}
