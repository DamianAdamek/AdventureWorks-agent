variable "project_id" {
  description = "GCP project of the service."
  type        = string
}

variable "region" {
  description = "Cloud Run region."
  type        = string
}

variable "name" {
  description = "Cloud Run service name; also the prefix of its service account (<name>-sa) and config secret (<name>-config)."
  type        = string
  default     = "toolbox"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,25}[a-z0-9]$", var.name))
    error_message = "Use 3-27 lowercase letters, digits and hyphens (the service account ID adds \"-sa\" and is limited to 30)."
  }
}

variable "image" {
  description = "MCP Toolbox container image."
  type        = string
}

variable "config_files" {
  description = "Toolbox YAML files (sources, tools, toolsets), merged in this order into one config file."
  type        = list(string)
}

variable "env" {
  description = "Plain environment variables; the YAML refers to them as $${NAME}."
  type        = map(string)
  default     = {}
}

variable "secret_env" {
  description = "Environment variables read from Secret Manager: variable name => secret ID and version. Pin the version, so that a new one rolls out a new revision."
  type = map(object({
    secret  = string
    version = optional(string, "latest")
  }))
  default = {}
}

variable "invoker_members" {
  description = "Extra principals allowed to call the service (e.g. user:..., group:...). Agents grant themselves access in agent-service."
  type        = list(string)
  default     = []
}

variable "max_instances" {
  description = "Maximum number of Cloud Run instances."
  type        = number
  default     = 2
}

variable "cpu" {
  description = "CPU limit per instance."
  type        = string
  default     = "1"
}

variable "memory" {
  description = "Memory limit per instance."
  type        = string
  default     = "512Mi"
}

variable "deletion_protection" {
  description = "Block deleting the Cloud Run service."
  type        = bool
  default     = true
}

variable "labels" {
  description = "Labels for the service and its secret."
  type        = map(string)
  default     = {}
}
