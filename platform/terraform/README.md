# Platform infrastructure (Terraform)

Terraform is applied locally with your own credentials (ADC). It owns the infrastructure and the
configuration of every service, but not the agents' images: a new agent version is released by the agent's
CD pipeline, without Terraform.

```
bootstrap/              state bucket + APIs; local state, applied once per project
modules/
  cloudsql/             Postgres instance, databases, generated passwords in Secret Manager
  toolbox-service/      MCP Toolbox on private Cloud Run, config from toolbox/
  agent-service/        one agent on private Cloud Run: service account, roles, platform env vars
envs/staging/
  foundation/           Artifact Registry, Cloud SQL, import bucket       state: staging/foundation
  services/             Toolbox and agents (reads foundation outputs)     state: staging/services
```

Each environment has two stacks because the Toolbox exits at startup when it cannot log in
to the database: the database has to be loaded after `foundation` and before `services`.
It also keeps day-to-day changes (new agent, new image, new tool) away from the database.

## Deploying an environment from scratch

1. `bootstrap/` (once per project, see its README).
2. Foundation:
   ```sh
   cd envs/staging/foundation && terraform init && terraform apply
   ```
3. Load the database into Cloud SQL as `postgres`: the dump, then `db/init/02_analytics_views.sql`, then
   `db/init/03_roles.sql` with `TOOLBOX_READER_PASSWORD` set. Connection name, import bucket and password
   secrets are in `terraform output`; read a password with
   `gcloud secrets versions access latest --secret=<secret>`.
4. Services:
   ```sh
   cd envs/staging/services && terraform init && terraform apply
   ```
   Every agent starts with a placeholder image ("It's running!").
5. Release each agent (see [Releasing an agent](#releasing-an-agent)).
6. Open an agent on localhost: `gcloud run services proxy sales-analyst --region europe-central2 --port 8080`.

`terraform output agents` (in `services`) lists, per agent, the image repository and the release and proxy commands.

To rebuild: `terraform destroy` in `services`, then in `foundation`, then the steps above from 2.

## Adding an agent

1. If it reads the database: add its tools and a toolset to `toolbox/tools.yaml`.
2. Write the agent in `agents/<name>/`. It reads its settings from the platform's environment
   variables and serves HTTP on `$PORT` (8080).
3. Add it to `agents` in `envs/<env>/services/terraform.tfvars` and apply `services`:
   ```hcl
   inventory-assistant = {
     toolset = "inventory"   # omit for an agent without database tools
   }
   ```
4. Release it.

The agent gets its own service account with Vertex AI, logging, tracing and metrics roles, permission
to call the Toolbox, a private Cloud Run service, and these environment variables:

| Variable | Value |
|---|---|
| `APP_ENV` | environment name (`staging`) |
| `GOOGLE_GENAI_USE_VERTEXAI` | `True` |
| `GOOGLE_CLOUD_PROJECT` | project ID |
| `GOOGLE_CLOUD_LOCATION` | model location (`gemini_location`) |
| `GEMINI_MODEL` | `gemini_model`, or the agent's `model` |
| `TOOLBOX_URL`, `TOOLSET` | Toolbox URL and the agent's toolset (only with `toolset`) |

The Toolbox is private, so the agent sends an ID token of its service account with the Toolbox URL as
the audience (`toolbox_adk.CredentialStrategy.workload_identity(target_audience=TOOLBOX_URL)`).

## Releasing an agent

Done by the agent's CD pipeline, or by hand with the same commands:

```sh
IMAGE=europe-central2-docker.pkg.dev/<project>/agents/sales-analyst:$(git rev-parse --short HEAD)
gcloud builds submit agents/sales-analyst --tag "$IMAGE"
gcloud run services update sales-analyst --region europe-central2 --image "$IMAGE"
```

- Use a new tag for every build: Cloud Run only rolls out a new revision when the image reference changes.
- Change only the image. Environment variables, scaling and labels belong to Terraform, which would revert
  them on its next apply. (With `google-github-actions/deploy-cloudrun`, set `skip_default_labels: true`.)
- Terraform ignores the image, so its later applies keep the released version. A service that Terraform
  re-creates (e.g. after a destroy) starts again with the placeholder and needs a release.
- Rollback: release the previous tag again (same command with the old `IMAGE`).

## Everyday changes

- **New or changed tool:** edit `toolbox/tools.yaml`, apply `services` (new config secret version, new revision).
- **Toolbox upgrade:** change `toolbox_image` here and the image in `docker-compose.yml`.
- **Password rotation:** bump `db_password_version` and apply `foundation`, re-run `03_roles.sql` with the new
  password, apply `services`.
- **Cost:** stop Cloud SQL when you are not working:
  `gcloud sql instances patch <instance> --activation-policy=NEVER` (`ALWAYS` to start). Terraform ignores this setting.

## Adding production

Copy `envs/staging` to `envs/prod`, then set in it:

- `backend.tf`: the prod state bucket and prefixes `prod/foundation`, `prod/services`;
- `terraform.tfvars`: `environment = "prod"`, the prod project, `deletion_protection = true`,
  `db_backups_enabled = true`, a larger `db_tier`.

`main.tf` and `variables.tf` stay identical. The agents' `config.py` accepts `APP_ENV` `dev` and `staging` only,
so add `prod` there first.
