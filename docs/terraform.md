## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.3 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.35 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.74.0 |
| <a name="provider_aws.cross_account"></a> [aws.cross\_account](#provider\_aws.cross\_account) | 6.74.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_tags"></a> [tags](#module\_tags) | cloudopsworks/tags/local | 1.0.10 |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_acm_certificate.imported](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate) | resource |
| [aws_acm_certificate.internal](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate) | resource |
| [aws_acm_certificate.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate) | resource |
| [aws_acm_certificate_validation.cross_cert_validation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate_validation) | resource |
| [aws_acm_certificate_validation.local_cert_validation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate_validation) | resource |
| [aws_route53_record.cross_cert_validation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record) | resource |
| [aws_route53_record.cross_cert_validation_addtl](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record) | resource |
| [aws_route53_record.local_cert_validation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record) | resource |
| [aws_route53_record.local_cert_validation_addtl](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record) | resource |
| [aws_acmpca_certificate_authority.private_ca](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/acmpca_certificate_authority) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |
| [aws_route53_zone.addtl_cross_zone](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/route53_zone) | data source |
| [aws_route53_zone.addtl_local_zone](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/route53_zone) | data source |
| [aws_route53_zone.cross_zone](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/route53_zone) | data source |
| [aws_route53_zone.local_zone](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/route53_zone) | data source |
| [aws_secretsmanager_secret.imported](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/secretsmanager_secret) | data source |
| [aws_secretsmanager_secret_version.imported](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/secretsmanager_secret_version) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_additional_domain_zones"></a> [additional\_domain\_zones](#input\_additional\_domain\_zones) | (Optional) Extra Route53 zones used to validate SANs outside domain\_zone. Used for cross-account validation only with cross\_account\_additional\_zones. Default: []. | `set(string)` | `[]` | no |
| <a name="input_alerts"></a> [alerts](#input\_alerts) | (Optional) Alert metadata forwarded by parent modules. Accepted for interface compatibility; no alarms are created. Default: {}. | <pre>object({<br/>    enabled       = optional(bool, false)<br/>    priority      = optional(number, 3)<br/>    sns_topic_arn = optional(string, "")<br/>  })</pre> | `{}` | no |
| <a name="input_certificate_type"></a> [certificate\_type](#input\_certificate\_type) | (Optional) Certificate mode: external (public ACM certificate, DNS validated), internal (issued by AWS Private CA) or imported (loaded from Secrets Manager). Default: "external". | `string` | `"external"` | no |
| <a name="input_create"></a> [create](#input\_create) | (Optional) Set to false to skip every ACM and Route53 resource. Default: true. | `bool` | `true` | no |
| <a name="input_cross_account"></a> [cross\_account](#input\_cross\_account) | (Optional) Validate the certificate in a Route53 zone of another AWS account, reached through the aws.cross\_account provider. Default: false. | `bool` | `false` | no |
| <a name="input_cross_account_additional_zones"></a> [cross\_account\_additional\_zones](#input\_cross\_account\_additional\_zones) | (Optional) With cross\_account, look up additional\_domain\_zones in the cross account and write their validation records there. Default: false. | `bool` | `false` | no |
| <a name="input_domain_alias"></a> [domain\_alias](#input\_domain\_alias) | (Optional) Host label prepended to domain\_zone, e.g. "app" gives "app.example.com". Default: "". | `string` | `""` | no |
| <a name="input_domain_alternates"></a> [domain\_alternates](#input\_domain\_alternates) | (Optional) Subject Alternative Names (SANs) of the certificate, as full domain names. Default: []. | `list(string)` | `[]` | no |
| <a name="input_domain_zone"></a> [domain\_zone](#input\_domain\_zone) | (Required for external/internal) Primary DNS zone of the certificate, also the Route53 zone used for DNS validation. Default: "example.com". | `string` | `"example.com"` | no |
| <a name="input_early_renewal_days"></a> [early\_renewal\_days](#input\_early\_renewal\_days) | (Optional) Days before expiry when ACM renews an internal certificate. Only used for internal certificates; 0 keeps the ACM default. Default: 0. | `string` | `0` | no |
| <a name="input_external_dns_zone"></a> [external\_dns\_zone](#input\_external\_dns\_zone) | (Optional) Skip Route53 entirely and publish the records from the acm\_certificate\_validation\_options output in an external DNS provider. Default: false. | `bool` | `false` | no |
| <a name="input_extra_tags"></a> [extra\_tags](#input\_extra\_tags) | Extra tags to add to the resources | `map(string)` | `{}` | no |
| <a name="input_imported_cert_secret_name"></a> [imported\_cert\_secret\_name](#input\_imported\_cert\_secret\_name) | (Required for imported) Name of the Secrets Manager secret holding the certificate as JSON with base64-encoded key, public\_key and optional cert\_chain. Default: "". | `string` | `""` | no |
| <a name="input_internal_ca_arn"></a> [internal\_ca\_arn](#input\_internal\_ca\_arn) | (Required for internal) ARN of an existing, active AWS Private CA that issues the certificate. Default: "". | `string` | `""` | no |
| <a name="input_is_hub"></a> [is\_hub](#input\_is\_hub) | Is this a hub or spoke configuration? | `bool` | `false` | no |
| <a name="input_name"></a> [name](#input\_name) | (Optional) Explicit Name tag for the certificate. Overrides name\_prefix when set. Default: "". | `string` | `""` | no |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | (Optional) Prefix for the generated Name tag "<name\_prefix>-<system\_name>" when name is empty. Default: "managed-cert". | `string` | `"managed-cert"` | no |
| <a name="input_options"></a> [options](#input\_options) | (Optional) ACM certificate options: certificate\_transparency (bool), exportable (bool) and key\_algorithm (string). Keys left out keep the ACM default. Default: {}. | `any` | `{}` | no |
| <a name="input_org"></a> [org](#input\_org) | Organization details | <pre>object({<br/>    organization_name = string<br/>    organization_unit = string<br/>    environment_type  = string<br/>    environment_name  = string<br/>  })</pre> | n/a | yes |
| <a name="input_private_zone"></a> [private\_zone](#input\_private\_zone) | (Optional) Look up the validation zones as private Route53 hosted zones. Default: false. | `bool` | `false` | no |
| <a name="input_spoke_def"></a> [spoke\_def](#input\_spoke\_def) | Spoke ID Number, must be a 3 digit number | `string` | `"001"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_acm_certificate_arn"></a> [acm\_certificate\_arn](#output\_acm\_certificate\_arn) | ARN of the ACM certificate created or imported by this module. For Route53-validated external certificates the ARN is returned only after validation completes. |
| <a name="output_acm_certificate_domain_name"></a> [acm\_certificate\_domain\_name](#output\_acm\_certificate\_domain\_name) | Primary domain name of the certificate. Null when create is false. |
| <a name="output_acm_certificate_expire_date"></a> [acm\_certificate\_expire\_date](#output\_acm\_certificate\_expire\_date) | Certificate expiration timestamp reported by ACM. |
| <a name="output_acm_certificate_id"></a> [acm\_certificate\_id](#output\_acm\_certificate\_id) | ID of the ACM certificate (same value as the unvalidated ARN). Null when create is false. |
| <a name="output_acm_certificate_issue_date"></a> [acm\_certificate\_issue\_date](#output\_acm\_certificate\_issue\_date) | Start of the certificate validity period (not\_before) reported by ACM. |
| <a name="output_acm_certificate_key_algorithm"></a> [acm\_certificate\_key\_algorithm](#output\_acm\_certificate\_key\_algorithm) | Key algorithm of the certificate (for example RSA\_2048 or EC\_prime256v1). Null when create is false. |
| <a name="output_acm_certificate_renewal_elegibility"></a> [acm\_certificate\_renewal\_elegibility](#output\_acm\_certificate\_renewal\_elegibility) | Deprecated: misspelled alias of acm\_certificate\_renewal\_eligibility, kept for backward compatibility. |
| <a name="output_acm_certificate_renewal_eligibility"></a> [acm\_certificate\_renewal\_eligibility](#output\_acm\_certificate\_renewal\_eligibility) | ACM renewal eligibility state for the managed certificate. |
| <a name="output_acm_certificate_status"></a> [acm\_certificate\_status](#output\_acm\_certificate\_status) | Current ACM certificate status returned by AWS. |
| <a name="output_acm_certificate_subject_alternative_names"></a> [acm\_certificate\_subject\_alternative\_names](#output\_acm\_certificate\_subject\_alternative\_names) | Subject alternative names on the certificate, as reported by ACM. Null when create is false. |
| <a name="output_acm_certificate_validation_options"></a> [acm\_certificate\_validation\_options](#output\_acm\_certificate\_validation\_options) | Domain validation records to publish when using external DNS automation for public certificates. |
| <a name="output_acm_certificate_validation_record_fqdns"></a> [acm\_certificate\_validation\_record\_fqdns](#output\_acm\_certificate\_validation\_record\_fqdns) | FQDNs of the Route53 validation records managed by this module. Empty when Route53 validation is not used. |
