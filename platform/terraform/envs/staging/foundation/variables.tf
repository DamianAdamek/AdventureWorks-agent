variable "project_id" {
  description = "GCP project of the environment."
  type        = string
}

variable "environment" {
  description = "Environment name, used in labels."
  type        = string
}

variable "region" {
  description = "Infrastructure region."
  type        = string
  default     = "europe-central2"
}

variable "deletion_protection" {
  description = "Protect the database and the import bucket from deletion. Turn off only where the data can be re-imported."
  type        = bool
  default     = true
}

variable "db_tier" {
  description = "Cloud SQL machine tier."
  type        = string
  default     = "db-f1-micro"
}

variable "db_backups_enabled" {
  description = "Daily Cloud SQL backups and point-in-time recovery."
  type        = bool
  default     = true
}

variable "db_password_version" {
  description = "Bump to rotate the database passwords (then re-run db/init/03_roles.sql and redeploy the Toolbox)."
  type        = number
  default     = 1
}
