variable "aws_region" {
  description = "Región de AWS donde se desplegarán los recursos"
  type        = string
  default     = "us-east-1"
  
  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]{1}$", var.aws_region))
    error_message = "La región debe tener un formato válido, por ejemplo: us-east-1, eu-west-1, etc."
  }
}

variable "environment" {
  description = "Entorno de despliegue (dev, qa, pdn, prod)"
  type        = string
  
  validation {
    condition     = contains(["dev", "qa", "pdn", "prod"], var.environment)
    error_message = "El entorno debe ser uno de: dev, qa, pdn, prod"
  }
}

variable "client" {
  description = "Nombre del cliente"
  type        = string
  
  validation {
    condition     = length(var.client) > 0
    error_message = "El nombre del cliente no puede estar vacío."
  }
}

variable "project" {
  description = "Nombre del proyecto"
  type        = string
  
  validation {
    condition     = length(var.project) > 0
    error_message = "El nombre del proyecto no puede estar vacío."
  }
}

variable "cloudfront_config" {
  description = "Configuración de distribuciones CloudFront"
  type = map(object({
    oac_description      = string
    oac_origin           = string
    oac_signing_behavior = string
    oac_signing_protocol = string
    web_acl_id           = optional(string, "")
    comment              = string
    default_root_object  = string
    enabled              = bool
    http_version         = string
    aliases              = optional(list(string), [])
    price_class          = string
    custom_error_responses = optional(map(object({
      error_caching_min_ttl = string
      error_code            = string
      response_code         = string
      response_page_path    = string
    })), {})
    s3_origin = optional(map(object({
      domain_name = string
      origin_path = optional(string, "")
    })), {})
    lb_origin = optional(map(object({
      origin_path            = optional(string, "")
      http_port              = optional(number, 80)
      https_port             = optional(number, 443)
      origin_protocol_policy = optional(string, "https-only")
      origin_ssl_protocol    = optional(string, "TLSv1.2")
    })), {})
    dns_origin = optional(map(object({
      domain_name            = string
      origin_path            = optional(string, "")
      http_port              = optional(number, 80)
      https_port             = optional(number, 443)
      origin_protocol_policy = optional(string, "https-only")
      origin_ssl_protocols   = optional(list(string), ["TLSv1.2"])
      origin_keepalive_timeout = optional(number, 5)
      origin_read_timeout    = optional(number, 30)
      custom_headers         = optional(map(string), {})
    })), {})
    lambda_origin = optional(map(object({
      domain_name              = string
      origin_path              = optional(string, "")
      oac_description          = optional(string, "OAC para Lambda Function URL")
      oac_signing_behavior     = optional(string, "always")
      oac_signing_protocol     = optional(string, "sigv4")
      https_port               = optional(number, 443)
      origin_ssl_protocols     = optional(list(string), ["TLSv1.2"])
      origin_keepalive_timeout = optional(number, 5)
      origin_read_timeout      = optional(number, 30)
    })), {})
    default_allowed_methods            = list(string)
    default_cached_methods             = list(string)
    default_target_origin              = string
    default_viewer_protocol_policy     = string
    default_cache_policy_id            = string
    default_response_headers_policy_id = optional(string, "")
    default_origin_request_policy_id   = optional(string, "")
    default_compress                   = bool

    # Clave de una política de response_headers_policies (excluyente con default_response_headers_policy_id)
    default_response_headers_policy_key = optional(string, null)

    default_function_association = optional(map(object({
      event_type   = string
      function_arn = string
    })), {})
    default_lambda_function_association = optional(map(object({
      event_type   = string
      lambda_arn   = string
      include_body = optional(bool, false)
    })), {})
    ordered_cache_behavior = optional(map(object({
      path_pattern               = string
      allowed_methods            = list(string)
      cached_methods             = list(string)
      target_origin_id           = string
      viewer_protocol_policy     = string
      cache_policy_id            = string
      origin_request_policy_id   = optional(string, "")
      response_headers_policy_id = optional(string, "")
      compress                   = bool

      # Clave de una política de response_headers_policies (excluyente con response_headers_policy_id)
      response_headers_policy_key = optional(string, null)

      function_association = optional(map(object({
        event_type   = string
        function_arn = string
      })), {})
      lambda_function_association = optional(map(object({
        event_type   = string
        lambda_arn   = string
        include_body = optional(bool, false)
      })), {})
    })), {})
    origin_group = optional(map(object({
      status_codes = list(number)
      members      = map(string)
    })), {})
    viewer_certificate = optional(map(object({
      acm_certificate_arn      = string
      minimum_protocol_version = string
      ssl_support_method       = string
    })), {})
    logging_config = optional(map(object({
      bucket          = string
      include_cookies = bool
      prefix          = string
    })), {})
    restriction_type = string
    geo_restriction_locations = optional(list(string), [])
    application = optional(string, "")
    additional_tags  = optional(map(string), {})
  }))
  
  validation {
    condition     = length(var.cloudfront_config) > 0
    error_message = "Debe proporcionar al menos una configuración de CloudFront."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : contains(["s3", "mediastore"], v.oac_origin)
    ])
    error_message = "El valor de oac_origin debe ser 's3' o 'mediastore'."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : contains(["always", "never", "no-override"], v.oac_signing_behavior)
    ])
    error_message = "El valor de oac_signing_behavior debe ser 'always', 'never' o 'no-override'."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : contains(["sigv4"], v.oac_signing_protocol)
    ])
    error_message = "El valor de oac_signing_protocol debe ser 'sigv4'."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : contains(["http1.1", "http2", "http2and3", "http3"], v.http_version)
    ])
    error_message = "El valor de http_version debe ser 'http1.1', 'http2', 'http2and3' o 'http3'."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : contains(["PriceClass_All", "PriceClass_200", "PriceClass_100"], v.price_class)
    ])
    error_message = "El valor de price_class debe ser 'PriceClass_All', 'PriceClass_200' o 'PriceClass_100'."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : contains(["allow-all", "https-only", "redirect-to-https"], v.default_viewer_protocol_policy)
    ])
    error_message = "El valor de default_viewer_protocol_policy debe ser 'allow-all', 'https-only' o 'redirect-to-https'."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : contains(["none", "whitelist", "blacklist"], v.restriction_type)
    ])
    error_message = "El valor de restriction_type debe ser 'none', 'whitelist' o 'blacklist'."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : 
        v.restriction_type == "none" || 
        (v.restriction_type != "none" && length(v.geo_restriction_locations) > 0)
    ])
    error_message = "Si restriction_type es 'whitelist' o 'blacklist', geo_restriction_locations no puede estar vacío."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : 
        length(v.s3_origin) > 0 || length(v.lb_origin) > 0 || length(v.dns_origin) > 0 || length(v.lambda_origin) > 0
    ])
    error_message = "Debe proporcionar al menos un origen S3, un origen de balanceador de carga, un origen DNS o un origen Lambda."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : 
        contains(keys(v.s3_origin), v.default_target_origin) || 
        contains(keys(v.lb_origin), v.default_target_origin) ||
        contains(keys(v.dns_origin), v.default_target_origin) ||
        contains(keys(v.lambda_origin), v.default_target_origin)
    ])
    error_message = "El valor de default_target_origin debe ser una clave válida en s3_origin, lb_origin, dns_origin o lambda_origin."
  }

  validation {
    condition = alltrue(flatten([
      for k, v in var.cloudfront_config : [
        for lk, l in v.lambda_origin : !can(regex("^https?://|/", l.domain_name))
      ]
    ]))
    error_message = "El domain_name de lambda_origin debe ser solo el hostname de la Function URL (sin 'https://' ni '/')."
  }

  validation {
    condition = alltrue(flatten([
      for k, v in var.cloudfront_config : [
        for lk, l in v.lambda_origin : contains(["always", "never", "no-override"], l.oac_signing_behavior) && l.oac_signing_protocol == "sigv4"
      ]
    ]))
    error_message = "En lambda_origin, oac_signing_behavior debe ser 'always', 'never' o 'no-override' y oac_signing_protocol debe ser 'sigv4'."
  }
  
  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : alltrue([
        for func_key, func in v.default_lambda_function_association : 
          contains(["viewer-request", "viewer-response", "origin-request", "origin-response"], func.event_type)
      ])
    ])
    error_message = "Los event_type para lambda_function_association deben ser: viewer-request, viewer-response, origin-request, origin-response."
  }

  validation {
    condition = alltrue([
      for k, v in var.cloudfront_config : v.default_response_headers_policy_key == null ? true : v.default_response_headers_policy_id == ""
    ])
    error_message = "default_response_headers_policy_key y default_response_headers_policy_id son excluyentes: si se define la clave, el id debe quedar vacío."
  }

  validation {
    condition = alltrue(flatten([
      for k, v in var.cloudfront_config : [
        for bk, b in v.ordered_cache_behavior : b.response_headers_policy_key == null ? true : b.response_headers_policy_id == ""
      ]
    ]))
    error_message = "response_headers_policy_key y response_headers_policy_id son excluyentes en ordered_cache_behavior: si se define la clave, el id debe quedar vacío."
  }
}

variable "response_headers_policies" {
  description = "Políticas de encabezados de respuesta (aws_cloudfront_response_headers_policy) a crear, por clave. Se asocian a un comportamiento con default_response_headers_policy_key o response_headers_policy_key, o por id con los campos *_id"
  type = map(object({
    comment = optional(string, null)
    security_headers = optional(object({
      strict_transport_security = optional(object({
        access_control_max_age_sec = number
        include_subdomains         = optional(bool, false)
        preload                    = optional(bool, false)
        override                   = optional(bool, true)
      }), null)
      content_type_options = optional(object({
        override = optional(bool, true)
      }), null)
      frame_options = optional(object({
        frame_option = string # DENY | SAMEORIGIN
        override     = optional(bool, true)
      }), null)
      referrer_policy = optional(object({
        referrer_policy = string
        override        = optional(bool, true)
      }), null)
      xss_protection = optional(object({
        protection = bool
        mode_block = optional(bool, null)
        report_uri = optional(string, null)
        override   = optional(bool, true)
      }), null)
      content_security_policy = optional(object({
        content_security_policy = string
        override                = optional(bool, true)
      }), null)
    }), null)
    cors = optional(object({
      access_control_allow_credentials = bool
      access_control_allow_headers     = list(string)
      access_control_allow_methods     = list(string)
      access_control_allow_origins     = list(string)
      access_control_expose_headers    = optional(list(string), [])
      access_control_max_age_sec       = optional(number, null)
      origin_override                  = optional(bool, true)
    }), null)
    custom_headers = optional(map(object({ # clave = nombre del encabezado
      value    = string
      override = optional(bool, true)
    })), {})
    remove_headers = optional(list(string), [])
  }))
  default = {}

  validation {
    condition = length([
      for k, p in var.response_headers_policies : k
      if p.cors == null && length(p.custom_headers) == 0 && length(p.remove_headers) == 0 && (
        p.security_headers == null ? true : (
          p.security_headers.strict_transport_security == null && p.security_headers.content_type_options == null &&
          p.security_headers.frame_options == null && p.security_headers.referrer_policy == null &&
          p.security_headers.xss_protection == null && p.security_headers.content_security_policy == null
        )
      )
    ]) == 0
    error_message = "Cada política de response_headers_policies debe definir al menos un encabezado de security_headers (security_headers = {} cuenta como vacío), cors, custom_headers o remove_headers."
  }

  validation {
    condition = length([
      for k, p in var.response_headers_policies : k
      if p.security_headers == null ? false : (
        p.security_headers.xss_protection == null ? false : (
          p.security_headers.xss_protection.mode_block == true && p.security_headers.xss_protection.report_uri != null
        )
      )
    ]) == 0
    error_message = "En xss_protection, report_uri no se puede usar con mode_block = true."
  }

  validation {
    condition = length([
      for k, p in var.response_headers_policies : k
      if length(distinct(p.remove_headers)) != length(p.remove_headers)
    ]) == 0
    error_message = "remove_headers no puede tener encabezados repetidos."
  }
}
