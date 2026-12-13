output "state_bucket" {
  description = "Bucket for Terraform state; use it in the gcs backend of every stack."
  value       = google_storage_bucket.tfstate.name
}

output "enabled_services" {
  description = "APIs enabled in the project by this stack."
  value       = sort([for s in google_project_service.this : s.service])
}
