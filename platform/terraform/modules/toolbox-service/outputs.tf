output "name" {
  description = "Cloud Run service name."
  value       = google_cloud_run_v2_service.this.name
}

output "uri" {
  description = "HTTPS URL of the service; also the audience of the ID tokens callers send."
  value       = google_cloud_run_v2_service.this.uri
}

output "service_account_email" {
  description = "Identity the Toolbox runs as."
  value       = google_service_account.this.email
}
