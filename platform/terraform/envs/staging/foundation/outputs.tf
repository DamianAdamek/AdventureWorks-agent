# Read by the services stack (terraform_remote_state) and by the import script.

output "registry" {
  description = "Docker registry for agent images: <registry>/<agent name>:<tag>."
  value       = "${google_artifact_registry_repository.agents.location}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.agents.repository_id}"
}

output "cloudsql_instance_name" {
  description = "Cloud SQL instance name."
  value       = module.cloudsql.instance_name
}

output "cloudsql_connection_name" {
  description = "project:region:instance, for cloud-sql-proxy."
  value       = module.cloudsql.connection_name
}

output "db_password_secrets" {
  description = "Database password secrets by role: secret ID and current version."
  value       = module.cloudsql.password_secrets
}

output "db_imports_bucket" {
  description = "Bucket for dumps imported into Cloud SQL."
  value       = google_storage_bucket.db_imports.name
}
