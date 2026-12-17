resource "aws_cloudfront_origin_access_control" "oac" {
  provider                          = aws.project
  for_each                          = var.cloudfront_config
  name                              = local.oac_names[each.key]
  description                       = each.value.oac_description
  origin_access_control_origin_type = each.value.oac_origin
  signing_behavior                  = each.value.oac_signing_behavior
  signing_protocol                  = each.value.oac_signing_protocol
}

resource "aws_cloudfront_origin_access_control" "oac_lambda" {
  provider                          = aws.project
  for_each                          = local.lambda_origins
  name                              = local.oac_lambda_names[each.key]
  description                       = each.value.config.oac_description
  origin_access_control_origin_type = "lambda"
  signing_behavior                  = each.value.config.oac_signing_behavior
  signing_protocol                  = each.value.config.oac_signing_protocol
}
resource "aws_cloudfront_vpc_origin" "lb" {
  provider = aws.project
  for_each = {
    for pair in flatten([
      for cf_key, cf in var.cloudfront_config : [
        for lb_key, lb in cf.lb_origin : {
          key    = "${cf_key}-${lb_key}"
          cf_key = cf_key
          lb_key = lb_key
          config = lb
        }
      ]
      ]) : pair.key => {
      cf_key = pair.cf_key
      lb_key = pair.lb_key
      config = pair.config
    }
  }

  vpc_origin_endpoint_config {
    name                   = local.vpc_origin_names[each.key]
    arn                    = data.aws_lb.lb[each.value.lb_key].arn
    http_port              = each.value.config.http_port
    https_port             = each.value.config.https_port
    origin_protocol_policy = each.value.config.origin_protocol_policy

    origin_ssl_protocols {
      items    = [each.value.config.origin_ssl_protocol]
      quantity = 1
    }
  }
}

resource "aws_cloudfront_distribution" "cloudfront" {
  provider = aws.project
  # checkov:skip=CKV_AWS_216: Se hace envío del enabled desde variables
  # checkov:skip=CKV2_AWS_32: Se hace envio del response header desde variables
  # checkov:skip=CKV2_AWS_47: Se hace envío del web_acl desde variables
  # checkov:skip=CKV_AWS_174: Se hace envío de la versión mínima de tls por medio de variables 
  for_each            = var.cloudfront_config
  web_acl_id          = each.value.web_acl_id
  comment             = each.value.comment
  default_root_object = each.value.default_root_object
  enabled             = each.value.enabled
  http_version        = each.value.http_version
  aliases             = each.value.aliases
  price_class         = each.value.price_class

  dynamic "custom_error_response" {
    for_each = each.value.custom_error_responses
    content {
      error_caching_min_ttl = custom_error_response.value["error_caching_min_ttl"]
      error_code            = custom_error_response.value["error_code"]
      response_code         = custom_error_response.value["response_code"]
      response_page_path    = custom_error_response.value["response_page_path"]
    }
  }

  dynamic "origin" { //Origins de s3
    for_each = each.value.s3_origin
    content {
      origin_id                = origin.key
      domain_name              = origin.value["domain_name"]
      origin_path              = origin.value["origin_path"]
      origin_access_control_id = aws_cloudfront_origin_access_control.oac[each.key].id
    }
  }

  dynamic "origin" { //Origins de vpc
    for_each = each.value.lb_origin
    content {
      origin_id   = origin.key
      domain_name = data.aws_lb.lb[origin.key].dns_name
      origin_path = origin.value["origin_path"]
      vpc_origin_config {
        vpc_origin_id = aws_cloudfront_vpc_origin.lb["${each.key}-${origin.key}"].id
      }
    }
  }

  dynamic "origin" { //Origins de DNS
    for_each = each.value.dns_origin
    content {
      origin_id   = origin.key
      domain_name = origin.value["domain_name"]
      origin_path = origin.value["origin_path"]
      
      custom_origin_config {
        http_port                = origin.value["http_port"]
        https_port               = origin.value["https_port"]
        origin_protocol_policy   = origin.value["origin_protocol_policy"]
        origin_ssl_protocols     = origin.value["origin_ssl_protocols"]
        origin_keepalive_timeout = origin.value["origin_keepalive_timeout"]
        origin_read_timeout      = origin.value["origin_read_timeout"]
      }

      dynamic "custom_header" {
        for_each = origin.value["custom_headers"]
        content {
          name  = custom_header.key
          value = custom_header.value
        }
      }
    }
  }

  dynamic "origin" { //Origins de Lambda Function URL con OAC
    for_each = each.value.lambda_origin
    content {
      origin_id                = origin.key
      domain_name              = origin.value["domain_name"]
      origin_path              = origin.value["origin_path"]
      origin_access_control_id = aws_cloudfront_origin_access_control.oac_lambda["${each.key}-${origin.key}"].id
      custom_origin_config {
        http_port                = 80
        https_port               = origin.value["https_port"]
        origin_protocol_policy   = "https-only"
        origin_ssl_protocols     = origin.value["origin_ssl_protocols"]
        origin_keepalive_timeout = origin.value["origin_keepalive_timeout"]
        origin_read_timeout      = origin.value["origin_read_timeout"]
      }
    }
  }
  default_cache_behavior {
    allowed_methods            = each.value.default_allowed_methods
    cached_methods             = each.value.default_cached_methods
    target_origin_id           = each.value.default_target_origin
    viewer_protocol_policy     = each.value.default_viewer_protocol_policy
    cache_policy_id            = local.default_cache_policy_ids[each.key]
    origin_request_policy_id   = local.default_origin_request_policy_ids[each.key]
    response_headers_policy_id = local.default_response_headers_policy_ids[each.key]
    compress                   = each.value.default_compress
    dynamic "function_association" {
      for_each = local.default_function_associations[each.key]
      content {
        event_type   = function_association.value["event_type"]
        function_arn = function_association.value["function_arn"]
      }
    }
    dynamic "lambda_function_association" {
      for_each = each.value.default_lambda_function_association
      content {
        event_type   = lambda_function_association.value["event_type"]
        lambda_arn   = lambda_function_association.value["lambda_arn"]
        include_body = lambda_function_association.value["include_body"]
      }
    }
  }

  dynamic "ordered_cache_behavior" {
    for_each = local.ordered_behaviors[each.key]
    content {
      path_pattern               = ordered_cache_behavior.value["path_pattern"]
      allowed_methods            = ordered_cache_behavior.value["allowed_methods"]
      cached_methods             = ordered_cache_behavior.value["cached_methods"]
      target_origin_id           = ordered_cache_behavior.value["target_origin_id"]
      viewer_protocol_policy     = ordered_cache_behavior.value["viewer_protocol_policy"]
      cache_policy_id            = ordered_cache_behavior.value["cache_policy_id"]
      origin_request_policy_id   = ordered_cache_behavior.value["origin_request_policy_id"]
      response_headers_policy_id = ordered_cache_behavior.value["response_headers_policy_id"]
      compress                   = ordered_cache_behavior.value["compress"]
      dynamic "function_association" {
        for_each = ordered_cache_behavior.value["function_association"]
        content {
          event_type   = function_association.value["event_type"]
          function_arn = function_association.value["function_arn"]
        }
      }
      dynamic "lambda_function_association" {
        for_each = ordered_cache_behavior.value["lambda_function_association"]
        content {
          event_type   = lambda_function_association.value["event_type"]
          lambda_arn   = lambda_function_association.value["lambda_arn"]
          include_body = lambda_function_association.value["include_body"]
        }
      }
    }
  }

  dynamic "viewer_certificate" {
    for_each = length(each.value.viewer_certificate) > 0 ? each.value.viewer_certificate : local.default_viewer_certificate
    content {
      acm_certificate_arn            = viewer_certificate.value["acm_certificate_arn"] == "" ? null : viewer_certificate.value["acm_certificate_arn"]
      cloudfront_default_certificate = viewer_certificate.value["acm_certificate_arn"] == "" ? true : false
      minimum_protocol_version       = viewer_certificate.value["minimum_protocol_version"]
      ssl_support_method             = viewer_certificate.value["acm_certificate_arn"] == "" || viewer_certificate.value["ssl_support_method"] == "" ? null : viewer_certificate.value["ssl_support_method"]
    }
  }

  dynamic "logging_config" {
    for_each = each.value.logging_config
    content {
      bucket          = logging_config.value["bucket"]
      include_cookies = logging_config.value["include_cookies"]
      prefix          = logging_config.value["prefix"]
    }
  }

  dynamic "origin_group" {
    for_each = each.value.origin_group
    content {
      origin_id = origin_group.key
      failover_criteria {
        status_codes = origin_group.value["status_codes"]
      }

      dynamic "member" {
        for_each = origin_group.value["members"]
        content {
          origin_id = member.key
        }
      }
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = each.value.restriction_type
      locations        = each.value.geo_restriction_locations
    }
  }

  tags = merge(
    {
      Name        = local.cloudfront_names[each.key]
      Application = each.value.application != "" ? each.value.application : null
    },
    each.value.additional_tags
  )
}

# ============================================================================
# Políticas y funciones propias (opcionales). Los comportamientos las usan por clave.
# ============================================================================
resource "aws_cloudfront_cache_policy" "this" {
  provider    = aws.project
  for_each    = var.cache_policies
  name        = local.cache_policy_names[each.key]
  comment     = each.value.comment
  min_ttl     = each.value.min_ttl
  default_ttl = each.value.default_ttl
  max_ttl     = each.value.max_ttl
  parameters_in_cache_key_and_forwarded_to_origin {
    enable_accept_encoding_gzip   = coalesce(each.value.enable_accept_encoding_gzip, each.value.max_ttl > 0)
    enable_accept_encoding_brotli = coalesce(each.value.enable_accept_encoding_brotli, each.value.max_ttl > 0)
    cookies_config {
      cookie_behavior = each.value.cookie_behavior
      dynamic "cookies" {
        for_each = length(each.value.cookies) > 0 ? [1] : []
        content {
          items = each.value.cookies
        }
      }
    }
    headers_config {
      header_behavior = each.value.header_behavior
      dynamic "headers" {
        for_each = length(each.value.headers) > 0 ? [1] : []
        content {
          items = each.value.headers
        }
      }
    }
    query_strings_config {
      query_string_behavior = each.value.query_string_behavior
      dynamic "query_strings" {
        for_each = length(each.value.query_strings) > 0 ? [1] : []
        content {
          items = each.value.query_strings
        }
      }
    }
  }
}

resource "aws_cloudfront_origin_request_policy" "this" {
  provider = aws.project
  for_each = var.origin_request_policies
  name     = local.origin_request_policy_names[each.key]
  comment  = each.value.comment
  cookies_config {
    cookie_behavior = each.value.cookie_behavior
    dynamic "cookies" {
      for_each = length(each.value.cookies) > 0 ? [1] : []
      content {
        items = each.value.cookies
      }
    }
  }
  headers_config {
    header_behavior = each.value.header_behavior
    dynamic "headers" {
      for_each = length(each.value.headers) > 0 ? [1] : []
      content {
        items = each.value.headers
      }
    }
  }
  query_strings_config {
    query_string_behavior = each.value.query_string_behavior
    dynamic "query_strings" {
      for_each = length(each.value.query_strings) > 0 ? [1] : []
      content {
        items = each.value.query_strings
      }
    }
  }
}

resource "aws_cloudfront_response_headers_policy" "this" {
  provider = aws.project
  for_each = var.response_headers_policies
  name     = local.response_headers_policy_names[each.key]
  comment  = each.value.comment
  dynamic "security_headers_config" {
    for_each = each.value.hsts != null || each.value.content_type_options || each.value.frame_option != null || each.value.referrer_policy != null || each.value.content_security_policy != null ? [1] : []
    content {
      dynamic "strict_transport_security" {
        for_each = each.value.hsts != null ? [each.value.hsts] : []
        content {
          access_control_max_age_sec = strict_transport_security.value.max_age_sec
          include_subdomains         = strict_transport_security.value.include_subdomains
          preload                    = strict_transport_security.value.preload
          override                   = true
        }
      }
      dynamic "content_type_options" {
        for_each = each.value.content_type_options ? [1] : []
        content {
          override = true
        }
      }
      dynamic "frame_options" {
        for_each = each.value.frame_option != null ? [each.value.frame_option] : []
        content {
          frame_option = frame_options.value
          override     = true
        }
      }
      dynamic "referrer_policy" {
        for_each = each.value.referrer_policy != null ? [each.value.referrer_policy] : []
        content {
          referrer_policy = referrer_policy.value
          override        = true
        }
      }
      dynamic "content_security_policy" {
        for_each = each.value.content_security_policy != null ? [each.value.content_security_policy] : []
        content {
          content_security_policy = content_security_policy.value
          override                = true
        }
      }
    }
  }
  dynamic "custom_headers_config" {
    for_each = length(each.value.custom_headers) > 0 ? [1] : []
    content {
      dynamic "items" {
        for_each = each.value.custom_headers
        content {
          header   = items.key
          value    = items.value
          override = true
        }
      }
    }
  }
}

resource "aws_cloudfront_function" "this" {
  provider = aws.project
  for_each = var.functions
  name     = local.function_names[each.key]
  runtime  = each.value.runtime
  comment  = each.value.comment
  publish  = each.value.publish
  code     = each.value.code
}

