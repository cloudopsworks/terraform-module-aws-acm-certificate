##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

locals {
  domain_name        = var.domain_alias != "" ? format("%s.%s", var.domain_alias, var.domain_zone) : var.domain_zone
  domain_validations = var.create && var.certificate_type == "external" ? aws_acm_certificate.this[0].domain_validation_options : []
  name_tag = {
    Name = var.name != "" ? var.name : format("%s-%s", var.name_prefix, local.system_name)
  }

  # Certificate options. Every key is optional: a key left out (or null) keeps the
  # provider/ACM default, and the options block is only rendered when one is set.
  certificate_transparency = try(tobool(var.options.certificate_transparency), null)
  certificate_exportable   = try(tobool(var.options.exportable), null)
  certificate_options = {
    certificate_transparency_logging_preference = local.certificate_transparency == null ? null : (local.certificate_transparency ? "ENABLED" : "DISABLED")
    export                                      = local.certificate_exportable == null ? null : (local.certificate_exportable ? "ENABLED" : "DISABLED")
  }
  certificate_options_enabled = local.certificate_transparency != null || local.certificate_exportable != null
  key_algorithm               = try(var.options.key_algorithm, "") != "" ? var.options.key_algorithm : null
  public_key_algorithms       = ["RSA_2048", "EC_prime256v1", "EC_secp384r1"]

  # Names covered by Route53 validation: domain_zone (apex and subdomains), then additional zones.
  route53_uncovered_domains = [
    for domain in concat([local.domain_name], var.domain_alternates) : domain
    if !(domain == var.domain_zone || endswith(domain, ".${var.domain_zone}")) && !contains(keys(local.addtl_zone_by_domain), domain)
  ]

  early_renewal_days = try(tonumber(var.early_renewal_days), 0)

  # Imported certificate payload, decoded once from Secrets Manager.
  imported_secret = try(jsondecode(data.aws_secretsmanager_secret_version.imported[0].secret_string), {})
}

resource "aws_acm_certificate" "this" {
  count                     = var.create && var.certificate_type == "external" ? 1 : 0
  domain_name               = local.domain_name
  subject_alternative_names = var.domain_alternates
  validation_method         = "DNS"
  key_algorithm             = local.key_algorithm
  tags                      = merge(local.all_tags, local.name_tag)
  dynamic "options" {
    for_each = local.certificate_options_enabled ? [local.certificate_options] : []
    content {
      certificate_transparency_logging_preference = options.value.certificate_transparency_logging_preference
      export                                      = options.value.export
    }
  }
  lifecycle {
    create_before_destroy = true
    precondition {
      condition     = local.key_algorithm == null || contains(local.public_key_algorithms, coalesce(local.key_algorithm, "RSA_2048"))
      error_message = "Public (external) certificates support options.key_algorithm RSA_2048, EC_prime256v1 or EC_secp384r1 only."
    }
    # Same cases that failed in earlier versions with an "Invalid index" error, now with a readable message.
    precondition {
      condition     = !(local.route53_local && length(var.additional_domain_zones) > 0) || length(local.route53_uncovered_domains) == 0
      error_message = "These names are neither in domain_zone nor in any of additional_domain_zones, so their validation records have no Route53 zone: ${join(", ", local.route53_uncovered_domains)}."
    }
  }
}

data "aws_secretsmanager_secret" "imported" {
  count = var.create && var.certificate_type == "imported" ? 1 : 0
  name  = var.imported_cert_secret_name
  lifecycle {
    precondition {
      condition     = var.imported_cert_secret_name != ""
      error_message = "imported_cert_secret_name must be set when certificate_type is \"imported\"."
    }
  }
}

data "aws_secretsmanager_secret_version" "imported" {
  count     = var.create && var.certificate_type == "imported" ? 1 : 0
  secret_id = data.aws_secretsmanager_secret.imported[0].arn
  lifecycle {
    postcondition {
      condition = (
        can(base64decode(jsondecode(self.secret_string)["key"])) &&
        can(base64decode(jsondecode(self.secret_string)["public_key"])) &&
        (lookup(jsondecode(self.secret_string), "cert_chain", null) == null || can(base64decode(jsondecode(self.secret_string)["cert_chain"])))
      )
      error_message = "The imported certificate secret must be a JSON document with base64-encoded \"key\" and \"public_key\" entries, and a base64-encoded \"cert_chain\" when present."
    }
  }
}

resource "aws_acm_certificate" "imported" {
  count             = var.create && var.certificate_type == "imported" ? 1 : 0
  private_key       = base64decode(local.imported_secret["key"])
  certificate_body  = base64decode(local.imported_secret["public_key"])
  certificate_chain = lookup(local.imported_secret, "cert_chain", null) == null ? null : base64decode(local.imported_secret["cert_chain"])
  tags              = local.all_tags
  dynamic "options" {
    for_each = local.certificate_options_enabled ? [local.certificate_options] : []
    content {
      certificate_transparency_logging_preference = options.value.certificate_transparency_logging_preference
      export                                      = options.value.export
    }
  }
  lifecycle {
    create_before_destroy = true
  }
}

data "aws_acmpca_certificate_authority" "private_ca" {
  count = var.create && var.certificate_type == "internal" ? 1 : 0
  arn   = var.internal_ca_arn
  lifecycle {
    precondition {
      condition     = var.internal_ca_arn != ""
      error_message = "internal_ca_arn must be set to an AWS Private CA ARN when certificate_type is \"internal\"."
    }
  }
}

resource "aws_acm_certificate" "internal" {
  count                     = var.create && var.certificate_type == "internal" ? 1 : 0
  certificate_authority_arn = data.aws_acmpca_certificate_authority.private_ca[0].arn
  domain_name               = local.domain_name
  subject_alternative_names = var.domain_alternates
  early_renewal_duration    = local.early_renewal_days > 0 ? format("P%sD", local.early_renewal_days) : null
  key_algorithm             = local.key_algorithm
  tags                      = local.all_tags
  dynamic "options" {
    for_each = local.certificate_options_enabled ? [local.certificate_options] : []
    content {
      certificate_transparency_logging_preference = options.value.certificate_transparency_logging_preference
      export                                      = options.value.export
    }
  }
  lifecycle {
    create_before_destroy = true
  }
}
