##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

# External (public) certificates validated through Route53 in the same account.
# Plan-only: runs in CI without AWS credentials.

mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { region = "us-east-1" }
  }
  mock_data "aws_route53_zone" {
    defaults = { zone_id = "ZMOCKZONE", id = "ZMOCKZONE" }
  }
}

mock_provider "aws" {
  alias = "cross_account"
}

override_resource {
  target = aws_acm_certificate.this
  values = {
    arn = "arn:aws:acm:us-east-1:111122223333:certificate/11111111-1111-1111-1111-111111111111"
    id  = "arn:aws:acm:us-east-1:111122223333:certificate/11111111-1111-1111-1111-111111111111"
    domain_validation_options = [
      { domain_name = "app.example.com", resource_record_name = "_a.app.example.com.", resource_record_type = "CNAME", resource_record_value = "_a.acm-validations.aws." },
      { domain_name = "*.app.example.com", resource_record_name = "_a.app.example.com.", resource_record_type = "CNAME", resource_record_value = "_a.acm-validations.aws." },
      { domain_name = "app.example.net", resource_record_name = "_b.app.example.net.", resource_record_type = "CNAME", resource_record_value = "_b.acm-validations.aws." },
    ]
  }
}

override_data {
  target = data.aws_route53_zone.addtl_local_zone
  values = { zone_id = "ZADDTLZONE" }
}

variables {
  org = {
    organization_name = "example"
    organization_unit = "platform"
    environment_type  = "test"
    environment_name  = "test"
  }
  domain_zone  = "example.com"
  domain_alias = "app"
}

run "defaults_create_dns_validated_public_certificate" {
  command = plan

  variables {
    domain_alternates = ["*.app.example.com"]
  }

  assert {
    condition     = length(aws_acm_certificate.this) == 1 && length(aws_acm_certificate.imported) == 0 && length(aws_acm_certificate.internal) == 0
    error_message = "certificate_type defaults to external and must create only the public certificate."
  }

  assert {
    condition     = aws_acm_certificate.this[0].domain_name == "app.example.com" && aws_acm_certificate.this[0].validation_method == "DNS"
    error_message = "The domain must be <domain_alias>.<domain_zone>, validated by DNS."
  }

  assert {
    condition     = aws_acm_certificate.this[0].subject_alternative_names == toset(["*.app.example.com"])
    error_message = "domain_alternates must become the certificate SANs."
  }

  assert {
    condition     = aws_acm_certificate.this[0].tags["Name"] == "managed-cert-platform-test-test-001-usea1"
    error_message = "The default Name tag must be <name_prefix>-<system_name>."
  }

  assert {
    condition     = length(aws_acm_certificate.this[0].options) == 0
    error_message = "An empty options map must not render an options block."
  }

  assert {
    condition     = local.key_algorithm == null
    error_message = "key_algorithm must stay unset (ACM default) unless options.key_algorithm is given."
  }

  assert {
    condition     = length(aws_route53_record.local_cert_validation) == 2 && length(aws_route53_record.local_cert_validation_addtl) == 0
    error_message = "One validation record per domain in domain_zone, none for additional zones."
  }

  assert {
    condition     = aws_route53_record.local_cert_validation["app.example.com"].zone_id == "ZMOCKZONE" && aws_route53_record.local_cert_validation["app.example.com"].ttl == 300
    error_message = "Local validation records must go to the domain_zone hosted zone with a 300s TTL."
  }

  assert {
    condition     = length(aws_acm_certificate_validation.local_cert_validation) == 1 && length(aws_acm_certificate_validation.cross_cert_validation) == 0
    error_message = "Local Route53 validation must wait for issuance in the same account only."
  }

  assert {
    condition     = length(data.aws_route53_zone.cross_zone) == 0 && length(aws_route53_record.cross_cert_validation) == 0
    error_message = "No cross-account lookups or records without cross_account."
  }
}

run "explicit_name_overrides_name_prefix" {
  command = plan

  variables {
    name        = "my-cert"
    name_prefix = "ignored"
  }

  assert {
    condition     = aws_acm_certificate.this[0].tags["Name"] == "my-cert"
    error_message = "name must override the generated Name tag."
  }
}

run "domain_zone_without_alias_is_the_certificate_domain" {
  command = plan

  variables {
    domain_alias = ""
  }

  assert {
    condition     = aws_acm_certificate.this[0].domain_name == "example.com"
    error_message = "With an empty domain_alias the certificate domain must be domain_zone."
  }
}

run "sans_in_additional_zones_validate_in_their_zone" {
  command = plan

  variables {
    domain_alternates       = ["*.app.example.com", "app.example.net"]
    additional_domain_zones = ["example.net"]
  }

  assert {
    condition     = keys(aws_route53_record.local_cert_validation_addtl) == ["app.example.net"]
    error_message = "Only the SAN outside domain_zone must get an additional-zone record."
  }

  assert {
    condition     = aws_route53_record.local_cert_validation_addtl["app.example.net"].zone_id == "ZADDTLZONE"
    error_message = "The additional-zone record must be written to the matching additional zone."
  }

  assert {
    condition     = length(aws_route53_record.local_cert_validation) == 2
    error_message = "Names in domain_zone must still validate in the primary zone."
  }
}

run "most_specific_additional_zone_wins" {
  command = plan

  # Zone matching is pure HCL; skip Route53 so the unmatched SAN does not need a zone.
  variables {
    domain_alternates       = ["api.app.example.net", "www.example.net", "badexample.net"]
    additional_domain_zones = ["example.net", "app.example.net"]
    external_dns_zone       = true
  }

  assert {
    condition     = local.addtl_zone_by_domain["api.app.example.net"] == "app.example.net"
    error_message = "A SAN matching several additional zones must use the longest (most specific) one."
  }

  assert {
    condition     = local.addtl_zone_by_domain["www.example.net"] == "example.net"
    error_message = "A SAN must map to the zone that contains it."
  }

  assert {
    condition     = !contains(keys(local.addtl_zone_by_domain), "badexample.net")
    error_message = "A zone must only match its apex and subdomains, not names that merely end with the same text."
  }
}

run "partial_options_keep_acm_defaults_for_missing_keys" {
  command = plan

  variables {
    options = {
      exportable = true
    }
  }

  assert {
    condition     = aws_acm_certificate.this[0].options[0].export == "ENABLED"
    error_message = "options.exportable=true must enable export."
  }

  assert {
    condition     = aws_acm_certificate.this[0].options[0].certificate_transparency_logging_preference == null
    error_message = "A missing options.certificate_transparency must keep the ACM default."
  }
}

run "full_options_keep_previous_behaviour" {
  command = plan

  variables {
    options = {
      certificate_transparency = false
      exportable               = false
      key_algorithm            = "EC_prime256v1"
    }
  }

  assert {
    condition = (
      aws_acm_certificate.this[0].options[0].certificate_transparency_logging_preference == "DISABLED" &&
      aws_acm_certificate.this[0].options[0].export == "DISABLED"
    )
    error_message = "Boolean options must map to ENABLED/DISABLED as before."
  }

  assert {
    condition     = aws_acm_certificate.this[0].key_algorithm == "EC_prime256v1"
    error_message = "options.key_algorithm must set the certificate key algorithm."
  }
}

run "external_dns_zone_skips_route53" {
  command = plan

  variables {
    external_dns_zone = true
  }

  assert {
    condition = (
      length(data.aws_route53_zone.local_zone) == 0 &&
      length(aws_route53_record.local_cert_validation) == 0 &&
      length(aws_acm_certificate_validation.local_cert_validation) == 0
    )
    error_message = "external_dns_zone must not look up zones, write records or wait for validation."
  }

  assert {
    condition     = length(output.acm_certificate_validation_options) == 3
    error_message = "external_dns_zone must expose the validation records to publish."
  }

  assert {
    condition     = output.acm_certificate_arn == "arn:aws:acm:us-east-1:111122223333:certificate/11111111-1111-1111-1111-111111111111"
    error_message = "Without Route53 validation the ARN output falls back to the certificate ARN."
  }
}

run "outputs_are_populated" {
  command = plan

  variables {
    domain_alternates = ["*.app.example.com"]
  }

  assert {
    condition     = output.acm_certificate_domain_name == "app.example.com"
    error_message = "acm_certificate_domain_name must report the certificate domain."
  }

  assert {
    condition     = output.acm_certificate_id == "arn:aws:acm:us-east-1:111122223333:certificate/11111111-1111-1111-1111-111111111111"
    error_message = "acm_certificate_id must report the certificate ID."
  }

  assert {
    condition     = output.acm_certificate_validation_options == null
    error_message = "Validation options are only exposed with external_dns_zone."
  }
}

run "create_false_creates_nothing" {
  command = plan

  variables {
    create = false
  }

  assert {
    condition = (
      length(aws_acm_certificate.this) == 0 &&
      length(aws_acm_certificate.imported) == 0 &&
      length(aws_acm_certificate.internal) == 0 &&
      length(data.aws_route53_zone.local_zone) == 0 &&
      length(aws_acm_certificate_validation.local_cert_validation) == 0
    )
    error_message = "create=false must skip every ACM and Route53 resource."
  }

  assert {
    condition     = output.acm_certificate_arn == "" && output.acm_certificate_id == null && output.acm_certificate_validation_record_fqdns == []
    error_message = "Outputs must keep their empty values when nothing is created."
  }
}

run "san_without_a_zone_fails_with_a_readable_error" {
  command = plan

  variables {
    domain_alternates       = ["app.example.net", "app.example.org"]
    additional_domain_zones = ["example.net"]
  }

  expect_failures = [aws_acm_certificate.this]
}

run "public_certificates_reject_private_only_key_algorithms" {
  command = plan

  variables {
    options = {
      key_algorithm = "RSA_4096"
    }
  }

  expect_failures = [aws_acm_certificate.this]
}
