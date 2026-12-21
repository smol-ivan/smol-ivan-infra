variable "domain_name" {
  description = "Domain for the Route 53 hosted zone, e.g. example.com."
  type        = string
}

variable "dns_records" {
  description = "Records to create in the hosted zone, keyed by an arbitrary unique label. Use name = \"\" for the zone root."
  type = map(object({
    name    = string
    type    = string
    ttl     = number
    records = list(string)
  }))
  default = {}
}

variable "budget_email" {
  description = "Email address that receives AWS Budgets alerts."
  type        = string
}

variable "budget_limit_usd" {
  description = "Monthly cost budget in USD."
  type        = number
  default     = 5
}

variable "state_key" {
  description = "S3 key of this stack's state file."
  type        = string
  default     = "stack/terraform.tfstate"
}

variable "github_repo" {
  description = "GitHub repository (owner/name) allowed to assume the CI plan role."
  type        = string
  default     = "smol-ivan/smol-ivan-infra"
}
