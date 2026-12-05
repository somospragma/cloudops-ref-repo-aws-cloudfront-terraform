# Provider aws real con credenciales falsas: no se contacta AWS (command = plan).
provider "aws" {
  alias                       = "project"
  region                      = "us-east-1"
  access_key                  = "fake"
  secret_key                  = "fake"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
}

variables {
  client      = "acme"
  project     = "demo"
  environment = "dev"
}

run "ordered_con_key_group" {
  command = plan

  variables {
    cloudfront_config = {
      site = {
        oac_description      = "OAC S3"
        oac_origin           = "s3"
        oac_signing_behavior = "always"
        oac_signing_protocol = "sigv4"
        comment              = "Distribución de prueba"
        default_root_object  = "index.html"
        enabled              = true
        http_version         = "http2"
        price_class          = "PriceClass_100"
        restriction_type     = "none"

        s3_origin = {
          web = { domain_name = "acme-demo-dev-s3-web.s3.us-east-1.amazonaws.com" }
        }

        default_allowed_methods        = ["GET", "HEAD"]
        default_cached_methods         = ["GET", "HEAD"]
        default_target_origin          = "web"
        default_viewer_protocol_policy = "redirect-to-https"
        default_cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
        default_compress               = true

        ordered_cache_behavior = {
          private = {
            path_pattern           = "/private/*"
            allowed_methods        = ["GET", "HEAD"]
            cached_methods         = ["GET", "HEAD"]
            target_origin_id       = "web"
            viewer_protocol_policy = "redirect-to-https"
            cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
            compress               = true
            trusted_key_groups     = ["K1EXAMPLE"]
          }
          public = {
            path_pattern           = "/public/*"
            allowed_methods        = ["GET", "HEAD"]
            cached_methods         = ["GET", "HEAD"]
            target_origin_id       = "web"
            viewer_protocol_policy = "redirect-to-https"
            cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
            compress               = true
          }
        }

        viewer_certificate = {
          default = {
            acm_certificate_arn      = ""
            minimum_protocol_version = "TLSv1"
            ssl_support_method       = null
          }
        }
      }
    }
  }

  assert {
    condition     = aws_cloudfront_distribution.cloudfront["site"].ordered_cache_behavior[0].trusted_key_groups == tolist(["K1EXAMPLE"])
    error_message = "El comportamiento 'private' debe exigir el key group K1EXAMPLE."
  }

  assert {
    condition     = try(length(aws_cloudfront_distribution.cloudfront["site"].ordered_cache_behavior[1].trusted_key_groups), 0) == 0
    error_message = "El comportamiento 'public' no debe exigir firma."
  }
}

run "default_con_key_group" {
  command = plan

  variables {
    cloudfront_config = {
      site = {
        oac_description      = "OAC S3"
        oac_origin           = "s3"
        oac_signing_behavior = "always"
        oac_signing_protocol = "sigv4"
        comment              = "Distribución de prueba"
        default_root_object  = "index.html"
        enabled              = true
        http_version         = "http2"
        price_class          = "PriceClass_100"
        restriction_type     = "none"

        s3_origin = {
          web = { domain_name = "acme-demo-dev-s3-web.s3.us-east-1.amazonaws.com" }
        }

        default_allowed_methods        = ["GET", "HEAD"]
        default_cached_methods         = ["GET", "HEAD"]
        default_target_origin          = "web"
        default_viewer_protocol_policy = "redirect-to-https"
        default_cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
        default_compress               = true
        default_trusted_key_groups     = ["K1EXAMPLE"]

        viewer_certificate = {
          default = {
            acm_certificate_arn      = ""
            minimum_protocol_version = "TLSv1"
            ssl_support_method       = null
          }
        }
      }
    }
  }

  assert {
    condition     = one(aws_cloudfront_distribution.cloudfront["site"].default_cache_behavior).trusted_key_groups == tolist(["K1EXAMPLE"])
    error_message = "El comportamiento predeterminado debe exigir el key group K1EXAMPLE."
  }
}

run "lista_vacia_sin_firma" {
  command = plan

  variables {
    cloudfront_config = {
      site = {
        oac_description      = "OAC S3"
        oac_origin           = "s3"
        oac_signing_behavior = "always"
        oac_signing_protocol = "sigv4"
        comment              = "Distribución de prueba"
        default_root_object  = "index.html"
        enabled              = true
        http_version         = "http2"
        price_class          = "PriceClass_100"
        restriction_type     = "none"

        s3_origin = {
          web = { domain_name = "acme-demo-dev-s3-web.s3.us-east-1.amazonaws.com" }
        }

        default_allowed_methods        = ["GET", "HEAD"]
        default_cached_methods         = ["GET", "HEAD"]
        default_target_origin          = "web"
        default_viewer_protocol_policy = "redirect-to-https"
        default_cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
        default_compress               = true

        ordered_cache_behavior = {
          private = {
            path_pattern           = "/private/*"
            allowed_methods        = ["GET", "HEAD"]
            cached_methods         = ["GET", "HEAD"]
            target_origin_id       = "web"
            viewer_protocol_policy = "redirect-to-https"
            cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
            compress               = true
            trusted_key_groups     = []
          }
        }

        viewer_certificate = {
          default = {
            acm_certificate_arn      = ""
            minimum_protocol_version = "TLSv1"
            ssl_support_method       = null
          }
        }
      }
    }
  }

  assert {
    condition     = try(length(aws_cloudfront_distribution.cloudfront["site"].ordered_cache_behavior[0].trusted_key_groups), 0) == 0
    error_message = "Una lista vacía no debe exigir firma."
  }
}
