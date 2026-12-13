variable "project_id" {
  description = "GCP project of the environment."
  type        = string
}

variable "environment" {
  description = "Environment name: APP_ENV of the agents, labels, and the state prefix of the foundation stack."
  type        = string
}

variable "region" {
  description = "Infrastructure region."
  type        = string
  default     = "europe-central2"
}

variable "state_bucket" {
  description = "Bucket with the foundation stack's state."
  type        = string
}

variable "deletion_protection" {
  description = "Protect the Cloud Run services from deletion."
  type        = bool
  default     = true
}

variable "toolbox_image" {
  description = "MCP Toolbox image; keep the version equal to docker-compose.yml."
  type        = string
}

variable "gemini_model" {
  description = "Default Gemini model ID for every agent."
  type        = string
}

variable "gemini_location" {
  description = "Vertex AI location of the model."
  type        = string
  default     = "europe-west3"
}

variable "invoker_members" {
  description = "Principals besides project Owners allowed to call the agents and the Toolbox (e.g. group:devs@example.com)."
  type        = list(string)
  default     = []
}

variable "agents" {
  description = <<-EOT
    Agents, by name. The name is the Cloud Run service, the image name in the registry
    and the prefix of the service account. Terraform creates each service with a
    placeholder image; releases are deployed by the agent's CD pipeline. Per agent:
      toolset       - Toolbox toolset to load; omit for an agent without database tools
      model         - Gemini model ID, if not gemini_model
      env           - extra environment variables
      max_instances - keep 1 while sessions are in memory
  EOT
  type = map(object({
    toolset       = optional(string)
    model         = optional(string)
    env           = optional(map(string), {})
    max_instances = optional(number, 1)
  }))
  default = {}
}
