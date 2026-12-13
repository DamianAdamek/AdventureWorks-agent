# MCP Toolbox configuration

- `tools.yaml`: tools and toolsets, shared by every environment. Tools use the source `aw-analytics`.
- `sources/local.yaml`: `aw-analytics` for local development (Postgres in Docker, `docker-compose.yml`).
- `sources/cloudsql.yaml`: `aw-analytics` on GCP (Cloud SQL connector); values come from environment
  variables set by Terraform.

Toolbox loads one source file and `tools.yaml` together. Locally that's `--configs`. On Cloud Run,
Terraform merges the two into one Secret Manager secret mounted as a file
(`platform/terraform/modules/toolbox-service`).
