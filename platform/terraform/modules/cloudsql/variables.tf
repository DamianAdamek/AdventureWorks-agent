variable "project_id" {
  description = "GCP project of the instance."
  type        = string
}

variable "region" {
  description = "Region of the instance and of its secrets."
  type        = string
}

variable "name" {
  description = "Instance name prefix. A random suffix is added, because Cloud SQL blocks reusing a deleted instance's name for about a week."
  type        = string
}

variable "database_version" {
  description = "Postgres version; keep it equal to the major version of the dump (pg_dump)."
  type        = string
  default     = "POSTGRES_19"
}

variable "tier" {
  description = "Machine tier. Shared-core tiers (db-f1-micro, db-g1-small) are the cheapest, without an SLA."
  type        = string
  default     = "db-f1-micro"
}

variable "availability_type" {
  description = "ZONAL, or REGIONAL for a standby in a second zone (twice the cost)."
  type        = string
  default     = "ZONAL"
}

variable "disk_size_gb" {
  description = "Initial disk size; the disk grows automatically."
  type        = number
  default     = 10
}

variable "backups_enabled" {
  description = "Daily backups and point-in-time recovery."
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Block deleting the instance (in Terraform and in GCP)."
  type        = bool
  default     = true
}

variable "databases" {
  description = "Databases to create on the instance."
  type        = set(string)
}

variable "sql_roles" {
  description = <<-EOT
    Login roles created by SQL scripts (not by the Cloud SQL API, which would make them
    members of cloudsqlsuperuser). For each one this module only generates a password and
    stores it in Secret Manager; the script that creates the role reads it from there.
  EOT
  type        = set(string)
  default     = []
}

variable "password_version" {
  description = "Bump to generate new passwords for postgres and every role in sql_roles. Passwords are write-only and never stored in state."
  type        = number
  default     = 1
}

variable "labels" {
  description = "Labels for the instance and the secrets."
  type        = map(string)
  default     = {}
}
