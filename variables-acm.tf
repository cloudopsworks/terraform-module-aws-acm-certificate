##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

## Certificate naming.
# The Name tag is applied to external certificates only.
#
# name: ""                      # (Optional) Explicit Name tag for the certificate. Overrides name_prefix when set. Default: "".
variable "name" {
  description = "(Optional) Explicit Name tag for the certificate. Overrides name_prefix when set. Default: \"\"."
  type        = string
  default     = ""
  nullable    = false
}

# name_prefix: "managed-cert"   # (Optional) Prefix for the generated Name tag "<name_prefix>-<system_name>" when name is empty. Default: "managed-cert".
variable "name_prefix" {
  description = "(Optional) Prefix for the generated Name tag \"<name_prefix>-<system_name>\" when name is empty. Default: \"managed-cert\"."
  type        = string
  default     = "managed-cert"
  nullable    = false
}

# create: true                  # (Optional) Set to false to skip every ACM and Route53 resource. Default: true.
variable "create" {
  description = "(Optional) Set to false to skip every ACM and Route53 resource. Default: true."
  type        = bool
  default     = true
  nullable    = false
}

# certificate_type: "external"  # (Optional) Certificate mode: external (public, DNS validated) | internal (AWS Private CA) | imported (Secrets Manager). Default: "external".
variable "certificate_type" {
  description = "(Optional) Certificate mode: external (public ACM certificate, DNS validated), internal (issued by AWS Private CA) or imported (loaded from Secrets Manager). Default: \"external\"."
  type        = string
  default     = "external"
  validation {
    condition     = can(regex("^(internal|external|imported)$", var.certificate_type))
    error_message = "The certificate_type must be either 'internal', 'external' or 'imported'."
  }
  nullable = false
}

## Certificate domain.
# The certificate domain is "<domain_alias>.<domain_zone>", or domain_zone alone when the alias is empty.
#
# domain_alias: "app"           # (Optional) Host label prepended to domain_zone, e.g. "app" gives "app.example.com". Default: "".
variable "domain_alias" {
  description = "(Optional) Host label prepended to domain_zone, e.g. \"app\" gives \"app.example.com\". Default: \"\"."
  type        = string
  default     = ""
  nullable    = false
}

# domain_zone: "example.com"    # (Required for external/internal) Primary DNS zone, also the Route53 zone used for validation. Default: "example.com".
variable "domain_zone" {
  description = "(Required for external/internal) Primary DNS zone of the certificate, also the Route53 zone used for DNS validation. Default: \"example.com\"."
  type        = string
  default     = "example.com"
  nullable    = false
}

# domain_alternates:            # (Optional) Subject Alternative Names (SANs) as full names. Default: [].
#   - "*.app.example.com"
#   - "app.example.net"
variable "domain_alternates" {
  description = "(Optional) Subject Alternative Names (SANs) of the certificate, as full domain names. Default: []."
  type        = list(string)
  default     = []
  nullable    = false
}

## Route53 zones that hold SANs outside domain_zone.
# Names inside domain_zone always validate there; any other SAN validates in the most specific additional zone that contains it.
# Cross-account validation uses these zones only when cross_account_additional_zones is true.
#
# additional_domain_zones:      # (Optional) Extra Route53 zones for SAN validation. Default: [].
#   - "example.net"
variable "additional_domain_zones" {
  description = "(Optional) Extra Route53 zones used to validate SANs outside domain_zone. Used for cross-account validation only with cross_account_additional_zones. Default: []."
  type        = set(string)
  default     = []
  nullable    = false
}

## Cross-account Route53 validation (external certificates only).
# Terragrunt maps cross_account.enabled to the module's boolean cross_account input.
# The other keys configure the aws.cross_account provider generated in terragrunt.hcl.
# When this module is called as a child module, pass a boolean and the aws.cross_account provider.
#
# cross_account:                # (Optional) Cross-account DNS validation settings. Default: disabled.
#   enabled: false              # (Optional) Create validation records in the zone of another AWS account. Default: false.
#   alias: "cross_account"      # (Optional) Alias of the generated AWS provider. Keep "cross_account" unless you know why. Default: "cross_account".
#   region: "us-east-1"         # (Optional) Region of the cross-account provider. Default: default.region from global-inputs.yaml.
#   sts_role_arn: "arn:aws:iam::111122223333:role/TerragruntCrossAccountRole" # (Optional) Role assumed in the DNS account. Default: default.sts_role_arn from global-inputs.yaml.
variable "cross_account" {
  description = "(Optional) Validate the certificate in a Route53 zone of another AWS account, reached through the aws.cross_account provider. Default: false."
  type        = bool
  default     = false
  nullable    = false
}

## Opt-in: also validate SANs from additional_domain_zones in the cross account.
# Before this flag existed, cross-account validation ignored additional_domain_zones.
# Enabling it on an existing deployment replaces the certificate validation resource once.
#
# cross_account_additional_zones: false # (Optional) Look up additional_domain_zones in the cross account and write their validation records there. Default: false.
variable "cross_account_additional_zones" {
  description = "(Optional) With cross_account, look up additional_domain_zones in the cross account and write their validation records there. Default: false."
  type        = bool
  default     = false
  nullable    = false
}

## DNS validation behaviour.
#
# private_zone: false           # (Optional) Look up the validation zones as private Route53 hosted zones. Default: false.
variable "private_zone" {
  description = "(Optional) Look up the validation zones as private Route53 hosted zones. Default: false."
  type        = bool
  default     = false
  nullable    = false
}

# external_dns_zone: false      # (Optional) Skip Route53 and publish the acm_certificate_validation_options output records yourself. Default: false.
variable "external_dns_zone" {
  description = "(Optional) Skip Route53 entirely and publish the records from the acm_certificate_validation_options output in an external DNS provider. Default: false."
  type        = bool
  default     = false
  nullable    = false
}

## Imported certificates (certificate_type = "imported").
# The secret is a JSON document with base64-encoded entries "key" and "public_key".
# The "cert_chain" entry is optional.
#
# imported_cert_secret_name: "" # (Required for imported) Name of the Secrets Manager secret holding the certificate. Default: "".
variable "imported_cert_secret_name" {
  description = "(Required for imported) Name of the Secrets Manager secret holding the certificate as JSON with base64-encoded key, public_key and optional cert_chain. Default: \"\"."
  type        = string
  default     = ""
  nullable    = false
}

## Internal certificates (certificate_type = "internal").
#
# internal_ca_arn: ""           # (Required for internal) ARN of an existing, active AWS Private CA. Default: "".
variable "internal_ca_arn" {
  description = "(Required for internal) ARN of an existing, active AWS Private CA that issues the certificate. Default: \"\"."
  type        = string
  default     = ""
  nullable    = false
}

# early_renewal_days: 30        # (Optional) Days before expiry when ACM renews an internal certificate. 0 keeps the ACM default. Default: 0.
variable "early_renewal_days" {
  description = "(Optional) Days before expiry when ACM renews an internal certificate. Only used for internal certificates; 0 keeps the ACM default. Default: 0."
  type        = string
  default     = 0
  nullable    = false
  validation {
    condition     = var.early_renewal_days == "" || try(tonumber(var.early_renewal_days) >= 0 && floor(tonumber(var.early_renewal_days)) == tonumber(var.early_renewal_days), false)
    error_message = "early_renewal_days must be a whole number of days, 0 or greater (an empty string means 0)."
  }
}

## Certificate options.
# Every key is optional and a key left out keeps the ACM default.
# Changing key_algorithm replaces the certificate.
#
# options:                      # (Optional) ACM certificate options. Default: {}.
#   certificate_transparency: true # (Optional) Certificate transparency logging: true (ENABLED) | false (DISABLED). Default: ACM default (ENABLED).
#   exportable: false           # (Optional) Allow exporting the public certificate and key: true (ENABLED, extra charges) | false (DISABLED). Default: ACM default (DISABLED).
#   key_algorithm: "RSA_2048"   # (Optional) Key algorithm for external/internal certificates: RSA_1024 | RSA_2048 | RSA_3072 | RSA_4096 | EC_prime256v1 | EC_secp384r1 | EC_secp521r1. Public certificates accept RSA_2048, EC_prime256v1 and EC_secp384r1. Default: RSA_2048.
variable "options" {
  description = "(Optional) ACM certificate options: certificate_transparency (bool), exportable (bool) and key_algorithm (string). Keys left out keep the ACM default. Default: {}."
  type        = any
  default     = {}
  nullable    = false
  validation {
    condition     = can(keys(var.options))
    error_message = "options must be a map/object, for example { certificate_transparency = true }."
  }
  validation {
    condition = alltrue([
      can(tobool(try(var.options.certificate_transparency, false))) || try(var.options.certificate_transparency, null) == null,
      can(tobool(try(var.options.exportable, false))) || try(var.options.exportable, null) == null,
    ])
    error_message = "options.certificate_transparency and options.exportable must be booleans."
  }
  validation {
    condition     = contains(["", "RSA_1024", "RSA_2048", "RSA_3072", "RSA_4096", "EC_prime256v1", "EC_secp384r1", "EC_secp521r1"], try(var.options.key_algorithm == null ? "" : tostring(var.options.key_algorithm), can(var.options.key_algorithm) ? "invalid" : ""))
    error_message = "options.key_algorithm must be one of RSA_1024, RSA_2048, RSA_3072, RSA_4096, EC_prime256v1, EC_secp384r1 or EC_secp521r1."
  }
}

## Alert metadata.
# Accepted and validated for parent modules that forward their alert settings.
# The module does not create alarms from these values.
#
# alerts:                       # (Optional) Alert settings. Default: {}.
#   enabled: false              # (Optional) Alert enablement flag. Default: false.
#   priority: 3                 # (Optional) Alert priority. Default: 3.
#   sns_topic_arn: ""           # (Optional) SNS topic ARN for alert notifications. Default: "".
variable "alerts" {
  description = "(Optional) Alert metadata forwarded by parent modules. Accepted for interface compatibility; no alarms are created. Default: {}."
  type = object({
    enabled       = optional(bool, false)
    priority      = optional(number, 3)
    sns_topic_arn = optional(string, "")
  })
  default  = {}
  nullable = false
}
