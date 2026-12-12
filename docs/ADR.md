# Architecture Decisions

**1. Own platform instead of the agents-cli generator**
Terraform, CI/CD and the repo layout are built by hand to learn how platform teams work. A generated project can serve as a reference only.

**2. Monorepo split into `platform/` and `agents/`**
One repo is faster while the platform keeps changing. It can be split into separate repos once the platform stabilises.

**3. AdventureWorks on PostgreSQL**
Rich business data across several domains, and Postgres is cheap on Cloud SQL. The same `pg_dump` seeds both the local database and Cloud SQL.

**4. Database access only via MCP Toolbox for Databases**
The agent can call only predefined, parameterised SQL tools from `tools.yaml`, never arbitrary SQL. The Toolbox uses a read-only role limited to views in the `analytics` schema.

**5. One Toolbox with per-agent toolsets**
A single service is simple to run and review. Toolsets organise tools but are not a security boundary; sensitive domains (e.g. HR) may later get their own Toolbox.

**6. Infrastructure in Warsaw (`europe-central2`), model in Frankfurt (`europe-west3`)**
Everything stays in the EU, and Frankfurt offers Gemini 3.5 Flash, which Warsaw does not. The model location is set in configuration, separately from the infrastructure region.

**7. Cloud Run for the agent and the Toolbox**
Standard containers fit standard CI/CD and scale to zero. Agent Runtime was skipped because it fits container pipelines less well.

**8. Code execution via `BuiltInCodeExecutor`**
Gemini runs the analysis code itself, with no extra infrastructure, since the Agent Engine sandbox is only available in `us-central1`. Only a separate `analyst` sub-agent executes code.

**9. Private services**
Neither service is public, so nobody can run up Gemini costs or reach the database. The agent calls the Toolbox via IAM, and developers access the agent through `gcloud run services proxy`.

**10. Terraform with a separate bootstrap**
The state bucket, Workload Identity Federation and the deployer account are created once by hand, because CI needs them before it can run. Everything else is applied by CI.

**11. CI/CD with evals as a quality gate**
Feature branch → PR (lint, tests, tool tests, `adk eval`) → merge to `main` → automatic deploy to staging. GitHub Actions authenticates with Workload Identity Federation, so there are no stored keys.
