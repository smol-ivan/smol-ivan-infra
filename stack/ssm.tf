locals {
  shared_parameters = {
    "dns/zone_id"              = aws_route53_zone.main.zone_id
    "dns/zone_name"            = aws_route53_zone.main.name
    "github/oidc_provider_arn" = aws_iam_openid_connect_provider.github.arn
    "terraform/state_bucket"   = local.state_bucket_name
  }
}

resource "aws_ssm_parameter" "shared" {
  for_each = local.shared_parameters

  name  = "/shared/${each.key}"
  type  = "String"
  value = each.value
}
