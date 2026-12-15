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
    default_cache_policy_id            = optional(string, "")
    default_cache_policy_key           = optional(string, "")
    default_response_headers_policy_id = optional(string, "")
    default_response_headers_policy_key = optional(string, "")
    default_origin_request_policy_id   = optional(string, "")
    default_origin_request_policy_key  = optional(string, "")
    default_compress                   = bool
    default_function_association = optional(map(object({
      event_type   = string
      function_arn = optional(string, "")
      function_key = optional(string, "")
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
      cache_policy_id            = optional(string, "")
      cache_policy_key           = optional(string, "")
      origin_request_policy_id   = optional(string, "")
      origin_request_policy_key  = optional(string, "")
      response_headers_policy_id = optional(string, "")
      response_headers_policy_key = optional(string, "")
      compress                   = bool
      function_association = optional(map(object({
        event_type   = string
        function_arn = optional(string, "")
        function_key = optional(string, "")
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
      for k, v in var.cloudfront_config :
      (v.default_cache_policy_id != "") != (v.default_cache_policy_key != "")
    ])
    error_message = "Cada distribución debe indicar default_cache_policy_id o default_cache_policy_key, y solo uno."
  }
  validation {
    condition = alltrue(flatten([
      for k, v in var.cloudfront_config : [
        for bk, b in v.ordered_cache_behavior : (b.cache_policy_id != "") != (b.cache_policy_key != "")
      ]
    ]))
    error_message = "Cada comportamiento ordenado debe indicar cache_policy_id o cache_policy_key, y solo uno."
  }
  validation {
    condition = alltrue(flatten([
      for k, v in var.cloudfront_config : concat(
        [v.default_cache_policy_key == "" ? true : contains(keys(var.cache_policies), v.default_cache_policy_key)],
        [v.default_origin_request_policy_key == "" ? true : contains(keys(var.origin_request_policies), v.default_origin_request_policy_key)],
        [v.default_response_headers_policy_key == "" ? true : contains(keys(var.response_headers_policies), v.default_response_headers_policy_key)],
        [for bk, b in v.ordered_cache_behavior : b.cache_policy_key == "" ? true : contains(keys(var.cache_policies), b.cache_policy_key)],
        [for bk, b in v.ordered_cache_behavior : b.origin_request_policy_key == "" ? true : contains(keys(var.origin_request_policies), b.origin_request_policy_key)],
        [for bk, b in v.ordered_cache_behavior : b.response_headers_policy_key == "" ? true : contains(keys(var.response_headers_policies), b.response_headers_policy_key)]
      )
    ]))
    error_message = "Cada *_policy_key debe existir como clave en cache_policies, origin_request_policies o response_headers_policies."
  }
  validation {
    condition = alltrue(flatten([
      for k, v in var.cloudfront_config : concat(
        [for fk, f in v.default_function_association : f.function_key == "" ? f.function_arn != "" : (f.function_arn == "" && contains(keys(var.functions), f.function_key))],
        [for bk, b in v.ordered_cache_behavior : [for fk, f in b.function_association : f.function_key == "" ? f.function_arn != "" : (f.function_arn == "" && contains(keys(var.functions), f.function_key))]]
      )
    ]))
    error_message = "Cada asociación de función debe indicar function_arn o una function_key que exista en functions, y solo una."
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
}

###########################################
########## Políticas y funciones propias ##
###########################################
variable "cache_policies" {
  description = "Políticas de caché a crear. Un comportamiento las usa por clave (default_cache_policy_key o cache_policy_key). Con max_ttl = 0 no se comprime y el comportamiento no cachea."
  type = map(object({
    comment                       = optional(string, "")
    min_ttl                       = optional(number, 0)
    default_ttl                   = optional(number, 86400)
    max_ttl                       = optional(number, 31536000)
    cookie_behavior               = optional(string, "none")
    cookies                       = optional(list(string), [])
    header_behavior               = optional(string, "none")
    headers                       = optional(list(string), [])
    query_string_behavior         = optional(string, "none")
    query_strings                 = optional(list(string), [])
    enable_accept_encoding_gzip   = optional(bool, null)
    enable_accept_encoding_brotli = optional(bool, null)
  }))
  default = {}
  validation {
    condition = alltrue([
      for k, v in var.cache_policies :
      v.min_ttl <= v.default_ttl && v.default_ttl <= v.max_ttl
    ])
    error_message = "En cada política de caché, min_ttl <= default_ttl <= max_ttl."
  }
  validation {
    condition = alltrue([
      for k, v in var.cache_policies :
      contains(["none", "whitelist", "allExcept", "all"], v.cookie_behavior) &&
      contains(["none", "whitelist"], v.header_behavior) &&
      contains(["none", "whitelist", "allExcept", "all"], v.query_string_behavior)
    ])
    error_message = "cookie_behavior y query_string_behavior: none, whitelist, allExcept o all. header_behavior: none o whitelist."
  }
}

variable "origin_request_policies" {
  description = "Políticas de petición al origen a crear. Un comportamiento las usa por clave (default_origin_request_policy_key u origin_request_policy_key)."
  type = map(object({
    comment               = optional(string, "")
    cookie_behavior       = optional(string, "none")
    cookies               = optional(list(string), [])
    header_behavior       = optional(string, "none")
    headers               = optional(list(string), [])
    query_string_behavior = optional(string, "none")
    query_strings         = optional(list(string), [])
  }))
  default = {}
  validation {
    condition = alltrue([
      for k, v in var.origin_request_policies :
      contains(["none", "whitelist", "all"], v.cookie_behavior) &&
      contains(["none", "whitelist", "allViewer", "allViewerAndWhitelistCloudFront", "allExcept"], v.header_behavior) &&
      contains(["none", "whitelist", "all"], v.query_string_behavior)
    ])
    error_message = "cookie_behavior y query_string_behavior: none, whitelist o all. header_behavior: none, whitelist, allViewer, allViewerAndWhitelistCloudFront o allExcept."
  }
}

variable "response_headers_policies" {
  description = "Políticas de encabezados de respuesta a crear. Un comportamiento las usa por clave (default_response_headers_policy_key o response_headers_policy_key)."
  type = map(object({
    comment = optional(string, "")
    hsts = optional(object({
      max_age_sec        = number
      include_subdomains = optional(bool, true)
      preload            = optional(bool, false)
    }), null)
    content_type_options    = optional(bool, false)
    frame_option            = optional(string, null)
    referrer_policy         = optional(string, null)
    content_security_policy = optional(string, null)
    custom_headers          = optional(map(string), {})
  }))
  default = {}
  validation {
    condition = alltrue([
      for k, v in var.response_headers_policies :
      v.frame_option == null ? true : contains(["DENY", "SAMEORIGIN"], v.frame_option)
    ])
    error_message = "frame_option debe ser DENY o SAMEORIGIN."
  }
}

variable "functions" {
  description = "CloudFront Functions a crear. Una asociación las usa por clave (function_key). El código lo entrega quien llama."
  type = map(object({
    runtime = optional(string, "cloudfront-js-2.0")
    comment = optional(string, "")
    publish = optional(bool, true)
    code    = string
  }))
  default = {}
  validation {
    condition = alltrue([
      for k, v in var.functions :
      contains(["cloudfront-js-1.0", "cloudfront-js-2.0"], v.runtime)
    ])
    error_message = "runtime debe ser cloudfront-js-1.0 o cloudfront-js-2.0."
  }
}

