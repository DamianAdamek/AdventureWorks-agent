output "instance_name" {
  description = "Instance name, including the random suffix."
  value       = google_sql_database_instance.this.name
}

output "connection_name" {
  description = "project:region:instance, for Cloud SQL connectors and the Auth Proxy."
  value       = google_sql_database_instance.this.connection_name
}

output "service_account_email" {
  description = "The instance's own service account; it needs read access to GCS for imports."
  value       = google_sql_database_instance.this.service_account_email_address
}

output "password_secrets" {
  description = "Password secrets by role (postgres and every sql_roles entry): secret ID and current version."
  value = {
    for role, s in google_secret_manager_secret.password : role => {
      secret  = s.secret_id
      version = google_secret_manager_secret_version.password[role].version
    }
  }
}
