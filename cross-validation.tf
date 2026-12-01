##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

# Validation records for names inside var.domain_zone, written to the zone in the
# account reached through the aws.cross_account provider.
resource "aws_route53_record" "cross_cert_validation" {
  provider = aws.cross_account
  for_each = {
    for dvo in local.domain_validations : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    } if local.route53_cross && (dvo.domain_name == var.domain_zone || endswith(dvo.domain_name, ".${var.domain_zone}"))
  }
  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = data.aws_route53_zone.cross_zone[0].id
}

# Validation records for SANs that live in one of var.additional_domain_zones in the
# cross account. Opt-in through var.cross_account_additional_zones so existing
# cross-account deployments keep their plan. SANs outside every known zone are left
# for the operator to validate, as in earlier versions.
resource "aws_route53_record" "cross_cert_validation_addtl" {
  provider = aws.cross_account
  for_each = {
    for dvo in local.domain_validations : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    } if local.route53_cross && contains(keys(local.cross_domain_zoneid_map), dvo.domain_name) && !(dvo.domain_name == var.domain_zone || endswith(dvo.domain_name, ".${var.domain_zone}"))
  }
  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = local.cross_domain_zoneid_map[each.key]
}

resource "aws_acm_certificate_validation" "cross_cert_validation" {
  count           = local.route53_cross ? 1 : 0
  certificate_arn = aws_acm_certificate.this[0].arn
  validation_record_fqdns = concat(
    [for record in aws_route53_record.cross_cert_validation : record.fqdn],
    [for record in aws_route53_record.cross_cert_validation_addtl : record.fqdn]
  )
}
