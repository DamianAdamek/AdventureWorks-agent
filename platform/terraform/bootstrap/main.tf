# Bootstrap: applied by hand, once per project, before anything in envs/.
#
# - the GCS bucket that holds the state of the other stacks (this stack's own
#   state stays local, see README.md)
# - the APIs the staging environment needs
#
# Everything else (Artifact Registry, Cloud SQL, secrets, service accounts,
# Cloud Run) lives in envs/staging.

locals {
  state_bucket_name = coalesce(var.state_bucket_name, "${var.project_id}-tfstate")

  services = toset([
    "cloudresourcemanager.googleapis.com", # project IAM bindings made by Terraform
    "iam.googleapis.com",                  # service accounts (agent-sa, toolbox-sa)
    "iamcredentials.googleapis.com",       # impersonating service accounts, ID tokens
    "artifactregistry.googleapis.com",     # Docker images of the agent and the Toolbox
    "cloudbuild.googleapis.com",           # building linux/amd64 images without a local Docker
    "run.googleapis.com",                  # Cloud Run: agent and Toolbox
    "sqladmin.googleapis.com",             # Cloud SQL (also used by the Cloud SQL connector)
    "secretmanager.googleapis.com",        # toolbox_reader password, tools.yaml
    "aiplatform.googleapis.com",           # Gemini on Vertex AI
    "cloudtrace.googleapis.com",           # traces of model and tool calls
    "logging.googleapis.com",
    "monitoring.googleapis.com", # dashboard of requests, errors, latency and tokens
  ])
}

resource "google_project_service" "this" {
  for_each = local.services

  service = each.value

  # Destroying this stack must not switch APIs off under the running environment.
  disable_on_destroy         = false
  disable_dependent_services = false
}

resource "google_storage_bucket" "tfstate" {
  name     = local.state_bucket_name
  location = var.region

  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  # Every state write is kept as a version, so a broken state can be restored.
  versioning {
    enabled = true
  }

  # Delete an old version once it has 10 newer ones and has been noncurrent for 30 days.
  lifecycle_rule {
    condition {
      num_newer_versions         = 10
      days_since_noncurrent_time = 30
    }
    action {
      type = "Delete"
    }
  }

  labels = {
    managed-by = "terraform"
    stack      = "bootstrap"
  }

  lifecycle {
    prevent_destroy = true
  }
}
