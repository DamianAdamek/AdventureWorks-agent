output "name" {
  description = "Cloud Run service name."
  value       = google_cloud_run_v2_service.this.name
}

output "uri" {
  description = "HTTPS URL of the service (private: call it with an ID token or through the proxy)."
  value       = google_cloud_run_v2_service.this.uri
}

output "region" {
  description = "Cloud Run region of the service."
  value       = google_cloud_run_v2_service.this.location
}

output "service_account_email" {
  description = "Identity the agent runs as."
  value       = google_service_account.this.email
}
