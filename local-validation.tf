##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

# Validation records for names inside var.domain_zone (apex and subdomains).
resource "aws_route53_record" "local_cert_validation" {
  for_each = {
    for dvo in local.domain_validations : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    } if local.route53_local && (dvo.domain_name == var.domain_zone || endswith(dvo.domain_name, ".${var.domain_zone}"))
  }
  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 300
  type            = each.value.type
  zone_id         = data.aws_route53_zone.local_zone[0].id
}

# Validation records for SANs that live in one of var.additional_domain_zones.
resource "aws_route53_record" "local_cert_validation_addtl" {
  for_each = {
    for dvo in local.domain_validations : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    } if local.route53_local && length(var.additional_domain_zones) > 0 && !(dvo.domain_name == var.domain_zone || endswith(dvo.domain_name, ".${var.domain_zone}"))
  }
  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 300
  type            = each.value.type
  zone_id         = local.domain_zoneid_map[each.key]
}

resource "aws_acm_certificate_validation" "local_cert_validation" {
  count           = local.route53_local ? 1 : 0
  certificate_arn = aws_acm_certificate.this[0].arn
  validation_record_fqdns = concat(
    [for record in aws_route53_record.local_cert_validation : record.fqdn],
    [for record in aws_route53_record.local_cert_validation_addtl : record.fqdn]
  )
}
