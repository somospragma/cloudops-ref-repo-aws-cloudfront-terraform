# response_headers_policies: políticas de encabezados de respuesta opcionales y su asociación por clave.

mock_provider "aws" {}

variables {
  client      = "acme"
  project     = "demo"
  environment = "dev"
  response_headers_policies = {
    sec = {
      comment = "Security headers"
      security_headers = {
        strict_transport_security = {
          access_control_max_age_sec = 31536000
          include_subdomains         = true
        }
        content_type_options    = {}
        frame_options           = { frame_option = "DENY" }
        referrer_policy         = { referrer_policy = "strict-origin-when-cross-origin" }
        xss_protection          = { protection = true, mode_block = true }
        content_security_policy = { content_security_policy = "default-src 'self'" }
      }
      custom_headers = {
        "x-demo" = { value = "1" }
        "x-keep" = { value = "2", override = false }
      }
      remove_headers = ["Server"]
    }
    cors = {
      cors = {
        access_control_allow_credentials = false
        access_control_allow_headers     = ["*"]
        access_control_allow_methods     = ["GET", "HEAD"]
        access_control_allow_origins     = ["https://app.example.com"]
        access_control_expose_headers    = ["x-request-id"]
        access_control_max_age_sec       = 600
      }
    }
  }
  cloudfront_config = {
    site = {
      oac_description                     = "OAC demo"
      oac_origin                          = "s3"
      oac_signing_behavior                = "always"
      oac_signing_protocol                = "sigv4"
      comment                             = "demo"
      default_root_object                 = "index.html"
      enabled                             = true
      http_version                        = "http2"
      price_class                         = "PriceClass_100"
      s3_origin                           = { web = { domain_name = "acme-demo-dev-s3-web.s3.us-east-1.amazonaws.com" } }
      default_allowed_methods             = ["GET", "HEAD"]
      default_cached_methods              = ["GET", "HEAD"]
      default_target_origin               = "web"
      default_viewer_protocol_policy      = "redirect-to-https"
      default_cache_policy_id             = "658327ea-f89d-4fab-a63d-7e88639e58f6"
      default_compress                    = true
      restriction_type                    = "none"
      viewer_certificate                  = { default = { acm_certificate_arn = "", minimum_protocol_version = "TLSv1", ssl_support_method = "sni-only" } }
      default_response_headers_policy_key = "sec"
      ordered_cache_behavior = {
        api = {
          path_pattern                = "/api/*"
          allowed_methods             = ["GET", "HEAD"]
          cached_methods              = ["GET", "HEAD"]
          target_origin_id            = "web"
          viewer_protocol_policy      = "https-only"
          cache_policy_id             = "658327ea-f89d-4fab-a63d-7e88639e58f6"
          response_headers_policy_key = "cors"
          compress                    = true
        }
      }
    }
  }
}

run "crea_politicas_y_las_asocia_por_clave" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = toset(keys(aws_cloudfront_response_headers_policy.policy)) == toset(["sec", "cors"]) && aws_cloudfront_response_headers_policy.policy["sec"].name == "acme-demo-dev-rhp-sec" && aws_cloudfront_response_headers_policy.policy["cors"].name == "acme-demo-dev-rhp-cors"
    error_message = "Una política por clave, con nombre <client>-<project>-<env>-rhp-<clave>"
  }

  assert {
    condition     = aws_cloudfront_response_headers_policy.policy["sec"].comment == "Security headers"
    error_message = "comment se pasa"
  }

  assert {
    condition     = aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].strict_transport_security[0].access_control_max_age_sec == 31536000 && aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].strict_transport_security[0].include_subdomains == true && aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].strict_transport_security[0].override == true
    error_message = "HSTS con override true por defecto"
  }

  assert {
    condition     = aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].frame_options[0].frame_option == "DENY" && aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].referrer_policy[0].referrer_policy == "strict-origin-when-cross-origin" && aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].content_security_policy[0].content_security_policy == "default-src 'self'"
    error_message = "frame_options, referrer_policy y CSP se pasan"
  }

  assert {
    condition     = aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].xss_protection[0].protection == true && aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].xss_protection[0].mode_block == true && length(aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].content_type_options) == 1
    error_message = "xss_protection y content_type_options se pasan"
  }

  assert {
    condition     = length(aws_cloudfront_response_headers_policy.policy["sec"].custom_headers_config[0].items) == 2 && length([for i in aws_cloudfront_response_headers_policy.policy["sec"].custom_headers_config[0].items : i if i.header == "x-keep" && i.value == "2" && i.override == false]) == 1
    error_message = "custom_headers: una entrada por encabezado, con su override"
  }

  assert {
    condition     = length(aws_cloudfront_response_headers_policy.policy["sec"].remove_headers_config[0].items) == 1 && one(aws_cloudfront_response_headers_policy.policy["sec"].remove_headers_config[0].items).header == "Server"
    error_message = "remove_headers se pasa"
  }

  assert {
    condition     = length(aws_cloudfront_response_headers_policy.policy["cors"].security_headers_config) == 0 && length(aws_cloudfront_response_headers_policy.policy["cors"].custom_headers_config) == 0 && length(aws_cloudfront_response_headers_policy.policy["cors"].remove_headers_config) == 0
    error_message = "Los bloques no definidos no se crean"
  }

  assert {
    condition     = aws_cloudfront_response_headers_policy.policy["cors"].cors_config[0].access_control_allow_credentials == false && aws_cloudfront_response_headers_policy.policy["cors"].cors_config[0].access_control_max_age_sec == 600 && aws_cloudfront_response_headers_policy.policy["cors"].cors_config[0].origin_override == true && length(aws_cloudfront_response_headers_policy.policy["cors"].cors_config[0].access_control_expose_headers) == 1
    error_message = "cors se pasa con origin_override true por defecto"
  }

  assert {
    condition     = aws_cloudfront_distribution.cloudfront["site"].default_cache_behavior[0].response_headers_policy_id == aws_cloudfront_response_headers_policy.policy["sec"].id
    error_message = "default_response_headers_policy_key resuelve al id de la política"
  }

  assert {
    condition     = one(aws_cloudfront_distribution.cloudfront["site"].ordered_cache_behavior).response_headers_policy_id == aws_cloudfront_response_headers_policy.policy["cors"].id && aws_cloudfront_response_headers_policy.policy["cors"].id != aws_cloudfront_response_headers_policy.policy["sec"].id
    error_message = "response_headers_policy_key en un comportamiento ordenado resuelve a su política"
  }

  assert {
    condition     = toset(keys(output.response_headers_policy_ids)) == toset(["sec", "cors"]) && output.response_headers_policy_ids["sec"] == aws_cloudfront_response_headers_policy.policy["sec"].id
    error_message = "response_headers_policy_ids devuelve el id por clave"
  }
}

run "sin_politicas_no_crea_nada" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = {}
    cloudfront_config = {
      site = {
        oac_description                = "OAC demo"
        oac_origin                     = "s3"
        oac_signing_behavior           = "always"
        oac_signing_protocol           = "sigv4"
        comment                        = "demo"
        default_root_object            = "index.html"
        enabled                        = true
        http_version                   = "http2"
        price_class                    = "PriceClass_100"
        s3_origin                      = { web = { domain_name = "acme-demo-dev-s3-web.s3.us-east-1.amazonaws.com" } }
        default_allowed_methods        = ["GET", "HEAD"]
        default_cached_methods         = ["GET", "HEAD"]
        default_target_origin          = "web"
        default_viewer_protocol_policy = "redirect-to-https"
        default_cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
        default_compress               = true
        restriction_type               = "none"
        viewer_certificate             = { default = { acm_certificate_arn = "", minimum_protocol_version = "TLSv1", ssl_support_method = "sni-only" } }
      }
    }
  }

  assert {
    condition     = length(aws_cloudfront_response_headers_policy.policy) == 0 && output.response_headers_policy_ids == {}
    error_message = "Sin response_headers_policies no se crea ninguna política"
  }
}

run "rechaza_politica_vacia" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = { empty = { comment = "nada" } }
  }

  expect_failures = [var.response_headers_policies]
}

run "rechaza_xss_con_mode_block_y_report_uri" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = {
      x = { security_headers = { xss_protection = { protection = true, mode_block = true, report_uri = "https://example.com/r" } } }
    }
  }

  expect_failures = [var.response_headers_policies]
}

run "rechaza_clave_e_id_en_el_comportamiento_por_defecto" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    cloudfront_config = {
      site = {
        oac_description                     = "OAC demo"
        oac_origin                          = "s3"
        oac_signing_behavior                = "always"
        oac_signing_protocol                = "sigv4"
        comment                             = "demo"
        default_root_object                 = "index.html"
        enabled                             = true
        http_version                        = "http2"
        price_class                         = "PriceClass_100"
        s3_origin                           = { web = { domain_name = "acme-demo-dev-s3-web.s3.us-east-1.amazonaws.com" } }
        default_allowed_methods             = ["GET", "HEAD"]
        default_cached_methods              = ["GET", "HEAD"]
        default_target_origin               = "web"
        default_viewer_protocol_policy      = "redirect-to-https"
        default_cache_policy_id             = "658327ea-f89d-4fab-a63d-7e88639e58f6"
        default_compress                    = true
        restriction_type                    = "none"
        viewer_certificate                  = { default = { acm_certificate_arn = "", minimum_protocol_version = "TLSv1", ssl_support_method = "sni-only" } }
        default_response_headers_policy_key = "sec"
        default_response_headers_policy_id  = "67f7725c-6f97-4210-82d7-5512b31e9d03"
      }
    }
  }

  expect_failures = [var.cloudfront_config]
}

run "rechaza_clave_e_id_en_comportamiento_ordenado" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    cloudfront_config = {
      site = {
        oac_description                = "OAC demo"
        oac_origin                     = "s3"
        oac_signing_behavior           = "always"
        oac_signing_protocol           = "sigv4"
        comment                        = "demo"
        default_root_object            = "index.html"
        enabled                        = true
        http_version                   = "http2"
        price_class                    = "PriceClass_100"
        s3_origin                      = { web = { domain_name = "acme-demo-dev-s3-web.s3.us-east-1.amazonaws.com" } }
        default_allowed_methods        = ["GET", "HEAD"]
        default_cached_methods         = ["GET", "HEAD"]
        default_target_origin          = "web"
        default_viewer_protocol_policy = "redirect-to-https"
        default_cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
        default_compress               = true
        restriction_type               = "none"
        viewer_certificate             = { default = { acm_certificate_arn = "", minimum_protocol_version = "TLSv1", ssl_support_method = "sni-only" } }
        ordered_cache_behavior = {
          api = {
            path_pattern                = "/api/*"
            allowed_methods             = ["GET", "HEAD"]
            cached_methods              = ["GET", "HEAD"]
            target_origin_id            = "web"
            viewer_protocol_policy      = "https-only"
            cache_policy_id             = "658327ea-f89d-4fab-a63d-7e88639e58f6"
            response_headers_policy_key = "sec"
            response_headers_policy_id  = "eaab4381-ed33-4a86-88ca-d9558dc6cd63"
            compress                    = true
          }
        }
      }
    }
  }

  expect_failures = [var.cloudfront_config]
}

run "acepta_politica_solo_con_security_headers" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = { cors = { remove_headers = ["Server"] }, sec = { security_headers = { content_type_options = {} } } }
  }

  assert {
    condition     = toset(keys(aws_cloudfront_response_headers_policy.policy)) == toset(["cors", "sec"])
    error_message = "Una política con solo security_headers es válida"
  }
}

run "acepta_politica_solo_con_cors" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = { cors = { remove_headers = ["Server"] }, sec = { cors = { access_control_allow_credentials = false, access_control_allow_headers = ["*"], access_control_allow_methods = ["GET"], access_control_allow_origins = ["*"] } } }
  }

  assert {
    condition     = toset(keys(aws_cloudfront_response_headers_policy.policy)) == toset(["cors", "sec"])
    error_message = "Una política con solo cors es válida"
  }
}

run "acepta_politica_solo_con_custom_headers" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = { cors = { remove_headers = ["Server"] }, sec = { custom_headers = { "x-demo" = { value = "1" } } } }
  }

  assert {
    condition     = toset(keys(aws_cloudfront_response_headers_policy.policy)) == toset(["cors", "sec"])
    error_message = "Una política con solo custom_headers es válida"
  }
}

run "acepta_politica_solo_con_remove_headers" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = { cors = { remove_headers = ["Server"] }, sec = { remove_headers = ["Server"] } }
  }

  assert {
    condition     = toset(keys(aws_cloudfront_response_headers_policy.policy)) == toset(["cors", "sec"])
    error_message = "Una política con solo remove_headers es válida"
  }
}

run "acepta_xss_con_report_uri_y_mode_block_false" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = {
      sec  = { security_headers = { xss_protection = { protection = true, mode_block = false, report_uri = "https://example.com/r" } } }
      cors = { remove_headers = ["Server"] }
    }
  }

  assert {
    condition     = toset(keys(aws_cloudfront_response_headers_policy.policy)) == toset(["cors", "sec"])
    error_message = "report_uri con mode_block = false es válido (AWS solo rechaza report_uri con mode_block = true)"
  }
}

run "acepta_xss_con_report_uri_sin_mode_block" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = {
      sec  = { security_headers = { xss_protection = { protection = true, report_uri = "https://example.com/r" } } }
      cors = { remove_headers = ["Server"] }
    }
  }

  assert {
    condition     = toset(keys(aws_cloudfront_response_headers_policy.policy)) == toset(["cors", "sec"])
    error_message = "report_uri sin mode_block es válido"
  }
}

run "rechaza_security_headers_vacio" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = {
      sec  = { security_headers = {} }
      cors = { remove_headers = ["Server"] }
    }
  }

  expect_failures = [var.response_headers_policies]
}

run "security_headers_vacio_junto_a_otro_bloque_no_genera_bloque_vacio" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = {
      sec  = { security_headers = {}, remove_headers = ["Server"] }
      cors = { remove_headers = ["Server"] }
    }
  }

  assert {
    condition     = length(aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config) == 0 && length(aws_cloudfront_response_headers_policy.policy["sec"].remove_headers_config) == 1
    error_message = "security_headers = {} no debe generar un security_headers_config vacío"
  }
}

run "rechaza_remove_headers_repetidos" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = {
      sec  = { remove_headers = ["Server", "Server"] }
      cors = { remove_headers = ["Server"] }
    }
  }

  expect_failures = [var.response_headers_policies]
}

run "atributos_opcionales_de_security_headers_y_cors" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    response_headers_policies = {
      sec = {
        security_headers = {
          strict_transport_security = { access_control_max_age_sec = 600, preload = true, override = false }
          frame_options             = { frame_option = "SAMEORIGIN", override = false }
          xss_protection            = { protection = true, report_uri = "https://example.com/r", override = false }
          content_security_policy   = { content_security_policy = "default-src 'self'", override = false }
        }
      }
      cors = {
        cors = {
          access_control_allow_credentials = true
          access_control_allow_headers     = ["*"]
          access_control_allow_methods     = ["GET"]
          access_control_allow_origins     = ["https://app.example.com"]
          origin_override                  = false
        }
      }
    }
  }

  assert {
    condition     = aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].strict_transport_security[0].preload == true && aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].strict_transport_security[0].override == false
    error_message = "preload y override de HSTS se pasan"
  }

  assert {
    condition     = aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].frame_options[0].override == false && aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].content_security_policy[0].override == false
    error_message = "override de frame_options y de CSP se pasan"
  }

  assert {
    condition     = aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].xss_protection[0].report_uri == "https://example.com/r" && aws_cloudfront_response_headers_policy.policy["sec"].security_headers_config[0].xss_protection[0].override == false
    error_message = "report_uri y override de xss_protection se pasan"
  }

  assert {
    condition     = length(aws_cloudfront_response_headers_policy.policy["cors"].cors_config[0].access_control_expose_headers) == 0 && aws_cloudfront_response_headers_policy.policy["cors"].cors_config[0].origin_override == false && aws_cloudfront_response_headers_policy.policy["cors"].cors_config[0].access_control_allow_credentials == true
    error_message = "Sin access_control_expose_headers no se genera el bloque; origin_override y allow_credentials se pasan"
  }
}

run "rechaza_clave_inexistente_en_el_comportamiento_por_defecto" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    cloudfront_config = {
      site = {
        oac_description                     = "OAC demo"
        oac_origin                          = "s3"
        oac_signing_behavior                = "always"
        oac_signing_protocol                = "sigv4"
        comment                             = "demo"
        default_root_object                 = "index.html"
        enabled                             = true
        http_version                        = "http2"
        price_class                         = "PriceClass_100"
        s3_origin                           = { web = { domain_name = "acme-demo-dev-s3-web.s3.us-east-1.amazonaws.com" } }
        default_allowed_methods             = ["GET", "HEAD"]
        default_cached_methods              = ["GET", "HEAD"]
        default_target_origin               = "web"
        default_viewer_protocol_policy      = "redirect-to-https"
        default_cache_policy_id             = "658327ea-f89d-4fab-a63d-7e88639e58f6"
        default_compress                    = true
        restriction_type                    = "none"
        viewer_certificate                  = { default = { acm_certificate_arn = "", minimum_protocol_version = "TLSv1", ssl_support_method = "sni-only" } }
        default_response_headers_policy_key = "nope"
      }
    }
  }

  expect_failures = [aws_cloudfront_distribution.cloudfront]
}

run "rechaza_clave_inexistente_en_comportamiento_ordenado" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    cloudfront_config = {
      site = {
        oac_description                = "OAC demo"
        oac_origin                     = "s3"
        oac_signing_behavior           = "always"
        oac_signing_protocol           = "sigv4"
        comment                        = "demo"
        default_root_object            = "index.html"
        enabled                        = true
        http_version                   = "http2"
        price_class                    = "PriceClass_100"
        s3_origin                      = { web = { domain_name = "acme-demo-dev-s3-web.s3.us-east-1.amazonaws.com" } }
        default_allowed_methods        = ["GET", "HEAD"]
        default_cached_methods         = ["GET", "HEAD"]
        default_target_origin          = "web"
        default_viewer_protocol_policy = "redirect-to-https"
        default_cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
        default_compress               = true
        restriction_type               = "none"
        viewer_certificate             = { default = { acm_certificate_arn = "", minimum_protocol_version = "TLSv1", ssl_support_method = "sni-only" } }
        ordered_cache_behavior = {
          api = {
            path_pattern                = "/api/*"
            allowed_methods             = ["GET", "HEAD"]
            cached_methods              = ["GET", "HEAD"]
            target_origin_id            = "web"
            viewer_protocol_policy      = "https-only"
            cache_policy_id             = "658327ea-f89d-4fab-a63d-7e88639e58f6"
            response_headers_policy_key = "nope"
            compress                    = true
          }
        }
      }
    }
  }

  expect_failures = [aws_cloudfront_distribution.cloudfront]
}
