# Services: the MCP Toolbox and the agents, all private Cloud Run services.
# Applied after the foundation stack and the database import.

data "terraform_remote_state" "foundation" {
  backend = "gcs"
  config = {
    bucket = var.state_bucket
    prefix = "${var.environment}/foundation"
  }
}

locals {
  foundation = data.terraform_remote_state.foundation.outputs
  repo_root  = "${path.module}/../../../../.."
}

module "toolbox" {
  source = "../../../modules/toolbox-service"

  project_id          = var.project_id
  region              = var.region
  name                = "toolbox"
  image               = var.toolbox_image
  invoker_members     = var.invoker_members
  deletion_protection = var.deletion_protection

  # Shared tools with the Cloud SQL source (locally: sources/local.yaml).
  config_files = [
    "${local.repo_root}/toolbox/sources/cloudsql.yaml",
    "${local.repo_root}/toolbox/tools.yaml",
  ]
  env = {
    CLOUD_SQL_PROJECT  = var.project_id
    CLOUD_SQL_REGION   = var.region
    CLOUD_SQL_INSTANCE = local.foundation.cloudsql_instance_name
  }
  secret_env = {
    TOOLBOX_READER_PASSWORD = local.foundation.db_password_secrets["toolbox_reader"]
  }
}

module "agent" {
  source   = "../../../modules/agent-service"
  for_each = var.agents

  project_id          = var.project_id
  region              = var.region
  name                = each.key
  app_env             = var.environment
  model               = coalesce(each.value.model, var.gemini_model)
  model_location      = var.gemini_location
  env                 = each.value.env
  max_instances       = each.value.max_instances
  invoker_members     = var.invoker_members
  deletion_protection = var.deletion_protection

  toolbox = each.value.toolset == null ? null : {
    service_name = module.toolbox.name
    url          = module.toolbox.uri
    toolset      = each.value.toolset
  }
}
