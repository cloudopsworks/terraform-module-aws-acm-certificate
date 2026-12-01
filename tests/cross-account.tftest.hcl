##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

# External certificates validated in a Route53 zone owned by another account,
# reached through the aws.cross_account provider. Plan-only.

mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { region = "us-east-1" }
  }
  mock_data "aws_route53_zone" {
    defaults = { zone_id = "ZLOCALZONE", id = "ZLOCALZONE" }
  }
}

mock_provider "aws" {
  alias = "cross_account"
  mock_data "aws_route53_zone" {
    defaults = { zone_id = "ZCROSSZONE", id = "ZCROSSZONE" }
  }
}

override_resource {
  target = aws_acm_certificate.this
  values = {
    arn = "arn:aws:acm:us-east-1:111122223333:certificate/22222222-2222-2222-2222-222222222222"
    domain_validation_options = [
      { domain_name = "api.example.com", resource_record_name = "_a.api.example.com.", resource_record_type = "CNAME", resource_record_value = "_a.acm-validations.aws." },
      { domain_name = "api.example.net", resource_record_name = "_b.api.example.net.", resource_record_type = "CNAME", resource_record_value = "_b.acm-validations.aws." },
      { domain_name = "api.example.org", resource_record_name = "_c.api.example.org.", resource_record_type = "CNAME", resource_record_value = "_c.acm-validations.aws." },
    ]
  }
}

override_data {
  target = data.aws_route53_zone.addtl_cross_zone
  values = { zone_id = "ZCROSSADDTL" }
}

variables {
  org = {
    organization_name = "example"
    organization_unit = "platform"
    environment_type  = "test"
    environment_name  = "test"
  }
  domain_zone       = "example.com"
  domain_alias      = "api"
  domain_alternates = ["api.example.net", "api.example.org"]
  cross_account     = true
}

run "cross_account_writes_records_in_the_dns_account" {
  command = plan

  assert {
    condition     = length(data.aws_route53_zone.cross_zone) == 1 && length(data.aws_route53_zone.local_zone) == 0
    error_message = "cross_account must look up domain_zone through the cross-account provider only."
  }

  assert {
    condition     = keys(aws_route53_record.cross_cert_validation) == ["api.example.com"]
    error_message = "Only names inside domain_zone get primary cross-account records."
  }

  assert {
    condition     = aws_route53_record.cross_cert_validation["api.example.com"].zone_id == "ZCROSSZONE" && aws_route53_record.cross_cert_validation["api.example.com"].ttl == 60
    error_message = "Cross-account records must use the cross-account zone and a 60s TTL."
  }

  assert {
    condition     = length(aws_route53_record.local_cert_validation) == 0 && length(aws_acm_certificate_validation.local_cert_validation) == 0
    error_message = "No same-account records or validation with cross_account."
  }

  assert {
    condition     = length(aws_acm_certificate_validation.cross_cert_validation) == 1
    error_message = "cross_account must wait for validation."
  }

  assert {
    condition     = length(aws_route53_record.cross_cert_validation_addtl) == 0
    error_message = "Without additional_domain_zones, SANs outside domain_zone are left alone, as before."
  }
}

run "additional_zones_are_ignored_cross_account_unless_opted_in" {
  command = plan

  variables {
    additional_domain_zones = ["example.net"]
  }

  assert {
    condition = (
      length(data.aws_route53_zone.addtl_cross_zone) == 0 &&
      length(data.aws_route53_zone.addtl_local_zone) == 0 &&
      length(aws_route53_record.cross_cert_validation_addtl) == 0
    )
    error_message = "Without cross_account_additional_zones the plan must match earlier versions: additional zones are ignored cross-account."
  }
}

run "cross_account_supports_additional_zones" {
  command = plan

  variables {
    additional_domain_zones        = ["example.net"]
    cross_account_additional_zones = true
  }

  assert {
    condition     = length(data.aws_route53_zone.addtl_cross_zone) == 1 && length(data.aws_route53_zone.addtl_local_zone) == 0
    error_message = "Additional zones must be looked up in the cross account."
  }

  assert {
    condition     = keys(aws_route53_record.cross_cert_validation_addtl) == ["api.example.net"]
    error_message = "Only SANs inside an additional zone get cross-account additional records."
  }

  assert {
    condition     = aws_route53_record.cross_cert_validation_addtl["api.example.net"].zone_id == "ZCROSSADDTL"
    error_message = "Additional cross-account records must go to the matching additional zone."
  }
}
