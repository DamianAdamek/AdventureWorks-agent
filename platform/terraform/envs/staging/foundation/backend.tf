terraform {
  backend "gcs" {
    bucket = "aw-agent-staging-tfstate"
    prefix = "staging/foundation"
  }
}
