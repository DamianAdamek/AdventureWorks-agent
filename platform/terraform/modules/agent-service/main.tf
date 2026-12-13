# One ADK agent as a private Cloud Run service with its own service account.
#
# The module is the platform's contract with agents: every agent gets the same
# environment variables (read by its config.py), Vertex AI and observability access,
# and, when it uses a Toolbox, permission to call it with its own ID token.
#
# Terraform owns the service's configuration; the agent's CD pipeline owns the image.
# The service starts with a placeholder image, and Terraform never changes the image
# afterwards: a configuration change rolls out with whatever image CD deployed last.

locals {
  labels = merge(var.labels, { component = "agent", agent = var.name })

  platform_env = merge(
    {
      APP_ENV                   = var.app_env
      GOOGLE_GENAI_USE_VERTEXAI = "True"
      GOOGLE_CLOUD_PROJECT      = var.project_id
      GOOGLE_CLOUD_LOCATION     = var.model_location
      GEMINI_MODEL              = var.model
    },
    var.toolbox == null ? {} : {
      TOOLBOX_URL = var.toolbox.url
      TOOLSET     = var.toolbox.toolset
    },
  )

  project_roles = toset(concat([
    "roles/aiplatform.user", # Gemini on Vertex AI
    "roles/logging.logWriter",
    "roles/cloudtrace.agent",
    "roles/monitoring.metricWriter",
  ], var.extra_project_roles))
}

resource "google_service_account" "this" {
  project      = var.project_id
  account_id   = "${var.name}-sa"
  display_name = "Agent: ${var.name}"
}

resource "google_project_iam_member" "this" {
  for_each = local.project_roles

  project = var.project_id
  role    = each.value
  member  = google_service_account.this.member
}

resource "google_cloud_run_v2_service_iam_member" "toolbox" {
  count = var.toolbox == null ? 0 : 1

  project  = var.project_id
  location = var.region
  name     = var.toolbox.service_name
  role     = "roles/run.invoker"
  member   = google_service_account.this.member
}

resource "google_secret_manager_secret_iam_member" "access" {
  for_each = var.secret_env

  project   = var.project_id
  secret_id = each.value.secret
  role      = "roles/secretmanager.secretAccessor"
  member    = google_service_account.this.member
}

resource "google_cloud_run_v2_service" "this" {
  project             = var.project_id
  name                = var.name
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL" # private through IAM; open with `gcloud run services proxy`
  deletion_protection = var.deletion_protection
  labels              = local.labels

  template {
    service_account = google_service_account.this.email
    timeout         = var.timeout
    labels          = local.labels

    scaling {
      min_instance_count = 0
      max_instance_count = var.max_instances
    }

    containers {
      image = var.initial_image

      ports {
        container_port = 8080 # Cloud Run passes it as PORT
      }

      resources {
        limits = {
          cpu    = var.cpu
          memory = var.memory
        }
        cpu_idle          = true # CPU billed only while handling requests
        startup_cpu_boost = true
      }

      dynamic "env" {
        for_each = merge(var.env, local.platform_env)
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

  lifecycle {
    # Set by the CD release (gcloud run services update --image ...).
    ignore_changes = [
      template[0].containers[0].image,
      client,
      client_version,
    ]

    precondition {
      condition     = length(setintersection(keys(var.env), keys(local.platform_env))) == 0
      error_message = "env of agent ${var.name} sets variables owned by the platform: ${join(", ", setintersection(keys(var.env), keys(local.platform_env)))}."
    }
  }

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
