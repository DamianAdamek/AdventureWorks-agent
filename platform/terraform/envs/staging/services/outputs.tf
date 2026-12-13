output "toolbox_url" {
  description = "URL of the MCP Toolbox (private)."
  value       = module.toolbox.uri
}

output "agents" {
  description = "Agents: URL, identity, where CD pushes images, how it releases them, and how to open one on localhost."
  value = {
    for name, agent in module.agent : name => {
      url             = agent.uri
      service_account = agent.service_account_email
      image           = "${local.foundation.registry}/${name}"
      release         = "gcloud run services update ${agent.name} --region ${agent.region} --image ${local.foundation.registry}/${name}:<tag>"
      proxy           = "gcloud run services proxy ${agent.name} --region ${agent.region} --port 8080"
    }
  }
}
