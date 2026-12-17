locals {
  # Generar nombres de recursos siguiendo la convención de nomenclatura estándar
  oac_names = {
    for k, v in var.cloudfront_config : k => "${var.client}-${var.project}-${var.environment}-oac-${k}"
  }
  
  # Crear un mapa para los nombres de orígenes VPC usando flatten para manejar los bucles anidados
  vpc_origin_names = {
    for pair in flatten([
      for cf_key, cf in var.cloudfront_config : [
        for lb_key, lb in cf.lb_origin : {
          key = "${cf_key}-${lb_key}"
          name = "${var.client}-${var.project}-${var.environment}-vpc-origin-${lb_key}"
        }
      ]
    ]) : pair.key => pair.name
  }
  
  # Aplanar los orígenes Lambda (Function URL) para crear un OAC por cada uno
  lambda_origins = {
    for pair in flatten([
      for cf_key, cf in var.cloudfront_config : [
        for lambda_key, lambda in cf.lambda_origin : {
          key        = "${cf_key}-${lambda_key}"
          cf_key     = cf_key
          lambda_key = lambda_key
          config     = lambda
        }
      ]
    ]) : pair.key => pair
  }
  oac_lambda_names = {
    for k, v in local.lambda_origins : k => "${var.client}-${var.project}-${var.environment}-oac-lambda-${v.cf_key}-${v.lambda_key}"
  }
  cloudfront_names = {
    for k, v in var.cloudfront_config : k => "${var.client}-${var.project}-${var.environment}-cloudfront-${k}"
  }

  governance_prefix = "${var.client}-${var.project}-${var.environment}"
  # Nombres de las políticas y funciones propias
  cache_policy_names            = { for k, v in var.cache_policies : k => "${local.governance_prefix}-cache-${k}" }
  origin_request_policy_names   = { for k, v in var.origin_request_policies : k => "${local.governance_prefix}-origin-request-${k}" }
  response_headers_policy_names = { for k, v in var.response_headers_policies : k => "${local.governance_prefix}-headers-${k}" }
  function_names                = { for k, v in var.functions : k => "${local.governance_prefix}-fn-${k}" }
  # Resolución por clave: si se indica la clave se usa la política creada por el módulo; si no, el id recibido.
  default_cache_policy_ids = {
    for k, v in var.cloudfront_config : k => v.default_cache_policy_key != "" ? aws_cloudfront_cache_policy.this[v.default_cache_policy_key].id : v.default_cache_policy_id
  }
  default_origin_request_policy_ids = {
    for k, v in var.cloudfront_config : k => v.default_origin_request_policy_key != "" ? aws_cloudfront_origin_request_policy.this[v.default_origin_request_policy_key].id : v.default_origin_request_policy_id
  }
  default_response_headers_policy_ids = {
    for k, v in var.cloudfront_config : k => v.default_response_headers_policy_key != "" ? aws_cloudfront_response_headers_policy.this[v.default_response_headers_policy_key].id : v.default_response_headers_policy_id
  }
  default_function_associations = {
    for k, v in var.cloudfront_config : k => {
      for fk, f in v.default_function_association : fk => {
        event_type   = f.event_type
        function_arn = f.function_key != "" ? aws_cloudfront_function.this[f.function_key].arn : f.function_arn
      }
    }
  }
  ordered_behaviors = {
    for k, v in var.cloudfront_config : k => {
      for bk, b in v.ordered_cache_behavior : bk => merge(b, {
        cache_policy_id            = b.cache_policy_key != "" ? aws_cloudfront_cache_policy.this[b.cache_policy_key].id : b.cache_policy_id
        origin_request_policy_id   = b.origin_request_policy_key != "" ? aws_cloudfront_origin_request_policy.this[b.origin_request_policy_key].id : b.origin_request_policy_id
        response_headers_policy_id = b.response_headers_policy_key != "" ? aws_cloudfront_response_headers_policy.this[b.response_headers_policy_key].id : b.response_headers_policy_id
        function_association = {
          for fk, f in b.function_association : fk => {
            event_type   = f.event_type
            function_arn = f.function_key != "" ? aws_cloudfront_function.this[f.function_key].arn : f.function_arn
          }
        }
      })
    }
  }
  # Sin viewer_certificate la distribución usa el certificado por defecto de CloudFront.
  default_viewer_certificate = {
    default = {
      acm_certificate_arn      = ""
      minimum_protocol_version = "TLSv1"
      ssl_support_method       = ""
    }
  }
}
