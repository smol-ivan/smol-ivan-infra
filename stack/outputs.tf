output "name_servers" {
  description = "Name servers of the hosted zone. Set these in Namecheap after copying the DNS records."
  value       = aws_route53_zone.main.name_servers
}

output "ci_plan_role_arn" {
  description = "ARN of the role assumed by the GitHub Actions plan job."
  value       = aws_iam_role.ci_plan.arn
}
