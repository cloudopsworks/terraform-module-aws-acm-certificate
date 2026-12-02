##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

locals {
  # The single certificate managed by this module, whatever its type.
  certificate = try(
    aws_acm_certificate.this[0],
    aws_acm_certificate.imported[0],
    aws_acm_certificate.internal[0],
    null
  )
}

output "acm_certificate_arn" {
  description = "ARN of the ACM certificate created or imported by this module. For Route53-validated external certificates the ARN is returned only after validation completes."
  value = try(aws_acm_certificate_validation.cross_cert_validation[0].certificate_arn,
    aws_acm_certificate_validation.local_cert_validation[0].certificate_arn,
    aws_acm_certificate.imported[0].arn,
    aws_acm_certificate.internal[0].arn,
    aws_acm_certificate.this[0].arn,
    ""
  )
}

output "acm_certificate_id" {
  description = "ID of the ACM certificate (same value as the unvalidated ARN). Null when create is false."
  value       = try(local.certificate.id, null)
}

output "acm_certificate_domain_name" {
  description = "Primary domain name of the certificate. Null when create is false."
  value       = try(local.certificate.domain_name, null)
}

output "acm_certificate_subject_alternative_names" {
  description = "Subject alternative names on the certificate, as reported by ACM. Null when create is false."
  value       = try(local.certificate.subject_alternative_names, null)
}

output "acm_certificate_key_algorithm" {
  description = "Key algorithm of the certificate (for example RSA_2048 or EC_prime256v1). Null when create is false."
  value       = try(local.certificate.key_algorithm, null)
}

output "acm_certificate_validation_options" {
  description = "Domain validation records to publish when using external DNS automation for public certificates."
  value       = var.create && var.external_dns_zone == true && var.certificate_type == "external" ? aws_acm_certificate.this[0].domain_validation_options : null
}

output "acm_certificate_validation_record_fqdns" {
  description = "FQDNs of the Route53 validation records managed by this module. Empty when Route53 validation is not used."
  value = concat(
    [for record in aws_route53_record.local_cert_validation : record.fqdn],
    [for record in aws_route53_record.local_cert_validation_addtl : record.fqdn],
    [for record in aws_route53_record.cross_cert_validation : record.fqdn],
    [for record in aws_route53_record.cross_cert_validation_addtl : record.fqdn]
  )
}

output "acm_certificate_status" {
  description = "Current ACM certificate status returned by AWS."
  value = try(aws_acm_certificate.this[0].status,
    aws_acm_certificate.imported[0].status,
    aws_acm_certificate.internal[0].status,
    null
  )
}

output "acm_certificate_renewal_eligibility" {
  description = "ACM renewal eligibility state for the managed certificate."
  value       = try(local.certificate.renewal_eligibility, null)
}

output "acm_certificate_renewal_elegibility" {
  description = "Deprecated: misspelled alias of acm_certificate_renewal_eligibility, kept for backward compatibility."
  value = try(aws_acm_certificate.this[0].renewal_eligibility,
    aws_acm_certificate.imported[0].renewal_eligibility,
    aws_acm_certificate.internal[0].renewal_eligibility,
    null
  )
}

output "acm_certificate_issue_date" {
  description = "Start of the certificate validity period (not_before) reported by ACM."
  value       = try(local.certificate.not_before, null)
}

output "acm_certificate_expire_date" {
  description = "Certificate expiration timestamp reported by ACM."
  value = try(aws_acm_certificate.this[0].not_after,
    aws_acm_certificate.imported[0].not_after,
    aws_acm_certificate.internal[0].not_after,
    null
  )
}
