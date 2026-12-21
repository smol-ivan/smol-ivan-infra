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
