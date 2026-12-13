variable "project_id" {
  description = "GCP project of the service."
  type        = string
}

variable "region" {
  description = "Cloud Run region."
  type        = string
}

variable "name" {
  description = "Agent name: Cloud Run service name and prefix of its service account (<name>-sa)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,25}[a-z0-9]$", var.name))
    error_message = "Use 3-27 lowercase letters, digits and hyphens (the service account ID adds \"-sa\" and is limited to 30)."
  }
}

variable "initial_image" {
  description = "Image the service is created with. Releases are deployed by CD, outside Terraform, and Terraform ignores the image from then on."
  type        = string
  default     = "us-docker.pkg.dev/cloudrun/container/hello"
}

variable "app_env" {
  description = "Value of APP_ENV for the agent's config."
  type        = string
}

variable "model" {
  description = "Gemini model ID (GEMINI_MODEL)."
  type        = string
}

variable "model_location" {
  description = "Vertex AI location of the model (GOOGLE_CLOUD_LOCATION); independent of the infrastructure region."
  type        = string
}

variable "toolbox" {
  description = "MCP Toolbox the agent calls, and the toolset it loads. Null for an agent without database tools."
  type = object({
    service_name = string
    url          = string
    toolset      = string
  })
  default = null
}

variable "env" {
  description = "Agent-specific environment variables. They cannot override the platform's variables (APP_ENV, GEMINI_MODEL, TOOLBOX_URL...)."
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

variable "extra_project_roles" {
  description = "Project roles for the agent's service account on top of the platform defaults."
  type        = list(string)
  default     = []
}

variable "invoker_members" {
  description = "Principals allowed to call the agent (e.g. user:..., group:...). Project Owners can call it anyway."
  type        = list(string)
  default     = []
}

variable "max_instances" {
  description = "Maximum number of Cloud Run instances. Keep 1 while sessions are in memory: a second instance would not see them."
  type        = number
  default     = 1
}

variable "cpu" {
  description = "CPU limit per instance."
  type        = string
  default     = "1"
}

variable "memory" {
  description = "Memory limit per instance."
  type        = string
  default     = "1Gi"
}

variable "timeout" {
  description = "Request timeout; one agent turn can make several model and tool calls."
  type        = string
  default     = "300s"
}

variable "deletion_protection" {
  description = "Block deleting the Cloud Run service."
  type        = bool
  default     = true
}

variable "labels" {
  description = "Labels for the service."
  type        = map(string)
  default     = {}
}
