##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

# Input validation. Plan-only; every run expects a variable validation error.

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
  external_dns_zone = true
}

run "rejects_unknown_certificate_type" {
  command = plan

  variables {
    certificate_type = "public"
  }

  expect_failures = [var.certificate_type]
}

run "rejects_unknown_key_algorithm" {
  command = plan

  variables {
    options = {
      key_algorithm = "RSA_9999"
    }
  }

  expect_failures = [var.options]
}

run "rejects_non_boolean_options" {
  command = plan

  variables {
    options = {
      exportable = "sometimes"
    }
  }

  expect_failures = [var.options]
}

run "rejects_negative_early_renewal" {
  command = plan

  variables {
    early_renewal_days = "-1"
  }

  expect_failures = [var.early_renewal_days]
}

run "rejects_non_numeric_early_renewal" {
  command = plan

  variables {
    early_renewal_days = "thirty"
  }

  expect_failures = [var.early_renewal_days]
}

run "rejects_bad_spoke_def" {
  command = plan

  variables {
    spoke_def = "1"
  }

  expect_failures = [var.spoke_def]
}

run "rejects_non_map_options" {
  command = plan

  variables {
    options = "garbage"
  }

  expect_failures = [var.options]
}

run "rejects_non_string_key_algorithm" {
  command = plan

  variables {
    options = {
      key_algorithm = ["RSA_2048"]
    }
  }

  expect_failures = [var.options]
}
