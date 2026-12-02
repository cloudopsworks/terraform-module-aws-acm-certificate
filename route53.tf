##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

locals {
  # Route53 lookups are only needed for public (external) certificates validated
  # through Route53. Internal and imported certificates never touch Route53.
  route53_validation  = var.create && var.certificate_type == "external" && var.external_dns_zone == false
  route53_local       = local.route53_validation && var.cross_account != true
  route53_cross       = local.route53_validation && var.cross_account == true
  route53_cross_addtl = local.route53_cross && var.cross_account_additional_zones

  # SAN -> additional zone. When several additional zones match a SAN, the most
  # specific (longest) zone wins. A zone matches its apex and its subdomains only.
  addtl_zone_matches = {
    for alternate in toset(var.domain_alternates) : alternate => [
      for zone in var.additional_domain_zones : format("%05d|%s", length(zone), zone)
      if alternate == zone || endswith(alternate, ".${zone}")
    ]
  }
  addtl_zone_by_domain = {
    for alternate, matches in local.addtl_zone_matches : alternate => split("|", reverse(sort(matches))[0])[1]
    if length(matches) > 0
  }
  domain_zoneid_map = {
    for alternate, zone in local.addtl_zone_by_domain : alternate => data.aws_route53_zone.addtl_local_zone[zone].zone_id
    if local.route53_local
  }
  cross_domain_zoneid_map = {
    for alternate, zone in local.addtl_zone_by_domain : alternate => data.aws_route53_zone.addtl_cross_zone[zone].zone_id
    if local.route53_cross_addtl
  }
}

data "aws_route53_zone" "local_zone" {
  count        = local.route53_local ? 1 : 0
  name         = var.domain_zone
  private_zone = var.private_zone
}

data "aws_route53_zone" "cross_zone" {
  count        = local.route53_cross ? 1 : 0
  provider     = aws.cross_account
  name         = var.domain_zone
  private_zone = var.private_zone
}

data "aws_route53_zone" "addtl_local_zone" {
  for_each     = local.route53_local ? toset(var.additional_domain_zones) : toset([])
  name         = each.key
  private_zone = var.private_zone
}

data "aws_route53_zone" "addtl_cross_zone" {
  for_each     = local.route53_cross_addtl ? toset(var.additional_domain_zones) : toset([])
  provider     = aws.cross_account
  name         = each.key
  private_zone = var.private_zone
}
