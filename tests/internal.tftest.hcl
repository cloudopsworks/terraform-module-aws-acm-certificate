##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

# Private certificates issued by AWS Private CA. Plan-only.

mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { region = "us-east-1" }
  }
}

mock_provider "aws" {
  alias = "cross_account"
}

variables {
  org = {
    organization_name = "example"
    organization_unit = "platform"
    environment_type  = "test"
    environment_name  = "test"
  }
  certificate_type  = "internal"
  domain_zone       = "internal.example.com"
  domain_alias      = "service"
  domain_alternates = ["service-alt.internal.example.com"]
  internal_ca_arn   = "arn:aws:acm-pca:us-east-1:111122223333:certificate-authority/12345678-1234-1234-1234-123456789012"
}

run "internal_certificate_uses_the_private_ca" {
  command = plan

  variables {
    early_renewal_days = 30
    options = {
      key_algorithm = "EC_secp384r1"
    }
  }

  assert {
    condition     = length(aws_acm_certificate.internal) == 1 && length(aws_acm_certificate.this) == 0 && length(aws_acm_certificate.imported) == 0
    error_message = "certificate_type=internal must create only the private certificate."
  }

  assert {
    condition     = aws_acm_certificate.internal[0].certificate_authority_arn == var.internal_ca_arn
    error_message = "The private certificate must be issued by internal_ca_arn."
  }

  assert {
    condition     = aws_acm_certificate.internal[0].domain_name == "service.internal.example.com"
    error_message = "The domain must be <domain_alias>.<domain_zone>."
  }

  assert {
    condition     = aws_acm_certificate.internal[0].early_renewal_duration == "P30D"
    error_message = "early_renewal_days must become an ISO-8601 day duration."
  }

  assert {
    condition     = aws_acm_certificate.internal[0].key_algorithm == "EC_secp384r1"
    error_message = "options.key_algorithm must apply to internal certificates."
  }

  assert {
    condition = (
      length(data.aws_route53_zone.local_zone) == 0 &&
      length(data.aws_route53_zone.cross_zone) == 0 &&
      length(aws_route53_record.local_cert_validation) == 0
    )
    error_message = "Internal certificates must not touch Route53."
  }
}

run "early_renewal_defaults_to_acm" {
  command = plan

  assert {
    condition     = aws_acm_certificate.internal[0].early_renewal_duration == null
    error_message = "early_renewal_days=0 must leave the ACM default."
  }
}

run "missing_private_ca_is_rejected" {
  command = plan

  variables {
    internal_ca_arn = ""
  }

  expect_failures = [data.aws_acmpca_certificate_authority.private_ca]
}

run "empty_early_renewal_string_means_acm_default" {
  command = plan

  variables {
    early_renewal_days = ""
  }

  assert {
    condition     = aws_acm_certificate.internal[0].early_renewal_duration == null
    error_message = "early_renewal_days=\"\" was accepted by earlier versions and must keep meaning 0."
  }
}

run "internal_outputs_come_from_the_private_certificate" {
  command = plan

  override_resource {
    target = aws_acm_certificate.internal
    values = {
      arn = "arn:aws:acm:us-east-1:111122223333:certificate/44444444-4444-4444-4444-444444444444"
    }
  }

  assert {
    condition     = output.acm_certificate_arn == "arn:aws:acm:us-east-1:111122223333:certificate/44444444-4444-4444-4444-444444444444"
    error_message = "The ARN output must come from the private certificate."
  }

  assert {
    condition     = output.acm_certificate_domain_name == "service.internal.example.com"
    error_message = "acm_certificate_domain_name must report the private certificate domain."
  }
}
