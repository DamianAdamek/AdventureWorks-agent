variable "project_id" {
  description = "GCP project that hosts the staging environment."
  type        = string
}

variable "region" {
  description = "Region of the infrastructure (Cloud Run, Cloud SQL, GCS, Artifact Registry). The model location is configured separately, on the agent."
  type        = string
  default     = "europe-central2"
}

variable "state_bucket_name" {
  description = "Name of the Terraform state bucket. Empty means \"<project_id>-tfstate\"."
  type        = string
  default     = ""
}
