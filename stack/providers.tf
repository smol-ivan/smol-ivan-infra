provider "aws" {
  region = "us-west-2"

  default_tags {
    tags = {
      project    = "shared-infra"
      managed_by = "terraform"
      repo       = "smol-ivan/smol-ivan-infra"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  account_id        = data.aws_caller_identity.current.account_id
  state_bucket_name = "smol-ivan-tfstate-${local.account_id}"
}
