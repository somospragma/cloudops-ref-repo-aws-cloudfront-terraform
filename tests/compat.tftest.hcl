# Retrocompatibilidad con v1.3.0: una configuración que NO usa response_headers_policies ni las
# claves *_key conserva recursos, claves de for_each, nombres y el id de política de encabezados
# que recibe cada comportamiento (literales calculados leyendo main.tf y locals.tf de v1.3.0).
# Estas aserciones deben pasar sin cambios contra upstream/main.

mock_provider "aws" {}

variables {
  client      = "acme"
  project     = "demo"
  environment = "dev"
  cloudfront_config = {
    site = {
      oac_description                    = "OAC demo"
      oac_origin                         = "s3"
      oac_signing_behavior               = "always"
      oac_signing_protocol               = "sigv4"
      comment                            = "demo"
      default_root_object                = "index.html"
      enabled                            = true
      http_version                       = "http2"
      price_class                        = "PriceClass_100"
      s3_origin                          = { web = { domain_name = "acme-demo-dev-s3-web.s3.us-east-1.amazonaws.com" } }
      default_allowed_methods            = ["GET", "HEAD"]
      default_cached_methods             = ["GET", "HEAD"]
      default_target_origin              = "web"
      default_viewer_protocol_policy     = "redirect-to-https"
      default_cache_policy_id            = "658327ea-f89d-4fab-a63d-7e88639e58f6"
      default_compress                   = true
      restriction_type                   = "none"
      viewer_certificate                 = { default = { acm_certificate_arn = "", minimum_protocol_version = "TLSv1", ssl_support_method = "sni-only" } }
      default_response_headers_policy_id = "67f7725c-6f97-4210-82d7-5512b31e9d03"
      ordered_cache_behavior = {
        api = {
          path_pattern               = "/api/*"
          allowed_methods            = ["GET", "HEAD"]
          cached_methods             = ["GET", "HEAD"]
          target_origin_id           = "web"
          viewer_protocol_policy     = "https-only"
          cache_policy_id            = "658327ea-f89d-4fab-a63d-7e88639e58f6"
          response_headers_policy_id = "eaab4381-ed33-4a86-88ca-d9558dc6cd63"
          compress                   = true
        }
        plain = {
          path_pattern           = "/plain/*"
          allowed_methods        = ["GET", "HEAD"]
          cached_methods         = ["GET", "HEAD"]
          target_origin_id       = "web"
          viewer_protocol_policy = "https-only"
          cache_policy_id        = "658327ea-f89d-4fab-a63d-7e88639e58f6"
          compress               = true
        }
      }
    }
  }
}

run "sin_politicas_igual_que_v1_3_0" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = toset(keys(aws_cloudfront_distribution.cloudfront)) == toset(["site"]) && toset(keys(aws_cloudfront_origin_access_control.oac)) == toset(["site"])
    error_message = "Las claves de la distribución y del OAC son las de cloudfront_config"
  }

  assert {
    condition     = aws_cloudfront_origin_access_control.oac["site"].name == "acme-demo-dev-oac-site"
    error_message = "El nombre del OAC no cambia"
  }

  assert {
    condition     = aws_cloudfront_distribution.cloudfront["site"].tags["Name"] == "acme-demo-dev-cloudfront-site"
    error_message = "El nombre de la distribución no cambia"
  }

  assert {
    condition     = aws_cloudfront_distribution.cloudfront["site"].default_cache_behavior[0].response_headers_policy_id == "67f7725c-6f97-4210-82d7-5512b31e9d03"
    error_message = "El id de política del comportamiento por defecto se pasa tal cual"
  }

  assert {
    condition     = length([for b in aws_cloudfront_distribution.cloudfront["site"].ordered_cache_behavior : b if b.path_pattern == "/api/*" && b.response_headers_policy_id == "eaab4381-ed33-4a86-88ca-d9558dc6cd63"]) == 1
    error_message = "El id de política de un comportamiento ordenado se pasa tal cual"
  }

  assert {
    condition     = length([for b in aws_cloudfront_distribution.cloudfront["site"].ordered_cache_behavior : b if b.path_pattern == "/plain/*" && b.response_headers_policy_id == ""]) == 1
    error_message = "Sin id de política el comportamiento ordenado no la tiene (default vacío de v1.3.0)"
  }

  assert {
    condition     = toset(keys(output.cloudfront_info)) == toset(["site"])
    error_message = "cloudfront_info conserva la clave"
  }
}
