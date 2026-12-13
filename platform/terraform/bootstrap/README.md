# Terraform bootstrap

Applied by hand, once per project, before anything in `envs/`. It creates:

- the GCS bucket for Terraform state of the other stacks (`<project_id>-tfstate`, versioned, protected by `prevent_destroy`);
- the APIs the staging environment needs (see `local.services` in `main.tf`).

This stack keeps its own state locally, in `terraform.tfstate` next to these files (ignored by git).
It is small and rarely changes, and it is the one stack that must exist before the bucket does.

## Prerequisites

- Billing is linked to the project and you are its Owner.
- Application Default Credentials with a quota project (done in stage 0):
  ```sh
  gcloud auth application-default login
  gcloud auth application-default set-quota-project aw-agent-staging
  ```

## Apply

```sh
cd platform/terraform/bootstrap
terraform init
terraform apply
```

Commit `.terraform.lock.hcl` if it changed. To change the stack later, edit the files and run `terraform apply` again.

Other stacks keep their state in the bucket, each under its own prefix, e.g. `envs/staging/foundation`:

```hcl
terraform {
  backend "gcs" {
    bucket = "aw-agent-staging-tfstate"
    prefix = "staging/foundation"
  }
}
```

## If the local state is lost

The resources keep running; only Terraform forgets them. Before the next apply, bring the bucket back into the state
(re-enabling an API that is already on needs no import):

```sh
terraform init
terraform import google_storage_bucket.tfstate aw-agent-staging-tfstate
terraform apply
```

## Destroying

Destroying this stack leaves the APIs enabled (`disable_on_destroy = false`). The bucket is deleted only after removing
`prevent_destroy`, and it must be emptied first, which deletes the state of every other stack.
