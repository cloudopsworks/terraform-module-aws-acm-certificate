##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

# Certificates imported from a Secrets Manager secret. Plan-only.

mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { region = "us-east-1" }
  }
  mock_data "aws_secretsmanager_secret" {
    defaults = { arn = "arn:aws:secretsmanager:us-east-1:111122223333:secret:certs/wildcard-AbCdEf" }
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
  certificate_type          = "imported"
  imported_cert_secret_name = "certs/wildcard"
}

run "imported_certificate_reads_the_secret" {
  command = plan

  override_data {
    target = data.aws_secretsmanager_secret_version.imported
    values = {
      secret_string = "{\"key\":\"S0VZ\",\"public_key\":\"Qk9EWQ==\",\"cert_chain\":\"Q0hBSU4=\"}"
    }
  }

  assert {
    condition     = length(aws_acm_certificate.imported) == 1 && length(aws_acm_certificate.this) == 0 && length(aws_acm_certificate.internal) == 0
    error_message = "certificate_type=imported must create only the imported certificate."
  }

  assert {
    condition     = aws_acm_certificate.imported[0].certificate_body == "BODY" && aws_acm_certificate.imported[0].certificate_chain == "CHAIN"
    error_message = "public_key and cert_chain must be base64-decoded from the secret."
  }

  assert {
    condition     = nonsensitive(aws_acm_certificate.imported[0].private_key == "KEY")
    error_message = "key must be base64-decoded from the secret."
  }

  assert {
    condition     = length(data.aws_route53_zone.local_zone) == 0 && length(data.aws_route53_zone.addtl_local_zone) == 0
    error_message = "Imported certificates must not look up Route53 zones."
  }
}

run "cert_chain_is_optional" {
  command = plan

  override_data {
    target = data.aws_secretsmanager_secret_version.imported
    values = {
      secret_string = "{\"key\":\"S0VZ\",\"public_key\":\"Qk9EWQ==\"}"
    }
  }

  assert {
    condition     = aws_acm_certificate.imported[0].certificate_chain == null
    error_message = "A secret without cert_chain must import the certificate without a chain."
  }
}

run "malformed_cert_chain_is_rejected_not_dropped" {
  command = plan

  override_data {
    target = data.aws_secretsmanager_secret_version.imported
    values = {
      secret_string = "{\"key\":\"S0VZ\",\"public_key\":\"Qk9EWQ==\",\"cert_chain\":\"%%%not-base64%%%\"}"
    }
  }

  expect_failures = [data.aws_secretsmanager_secret_version.imported]
}

run "imported_outputs_come_from_the_imported_certificate" {
  command = plan

  override_data {
    target = data.aws_secretsmanager_secret_version.imported
    values = {
      secret_string = "{\"key\":\"S0VZ\",\"public_key\":\"Qk9EWQ==\"}"
    }
  }

  override_resource {
    target = aws_acm_certificate.imported
    values = {
      arn = "arn:aws:acm:us-east-1:111122223333:certificate/33333333-3333-3333-3333-333333333333"
      id  = "arn:aws:acm:us-east-1:111122223333:certificate/33333333-3333-3333-3333-333333333333"
    }
  }

  assert {
    condition = (
      output.acm_certificate_arn == "arn:aws:acm:us-east-1:111122223333:certificate/33333333-3333-3333-3333-333333333333" &&
      output.acm_certificate_id == output.acm_certificate_arn
    )
    error_message = "ARN and ID outputs must come from the imported certificate."
  }

  assert {
    condition     = output.acm_certificate_validation_record_fqdns == [] && output.acm_certificate_validation_options == null
    error_message = "Imported certificates have no DNS validation outputs."
  }
}

run "secret_without_key_fails_with_a_clear_error" {
  command = plan

  override_data {
    target = data.aws_secretsmanager_secret_version.imported
    values = {
      secret_string = "{\"public_key\":\"Qk9EWQ==\"}"
    }
  }

  expect_failures = [data.aws_secretsmanager_secret_version.imported]
}

run "missing_secret_name_is_rejected" {
  command = plan

  variables {
    imported_cert_secret_name = ""
  }

  expect_failures = [data.aws_secretsmanager_secret.imported]
}
