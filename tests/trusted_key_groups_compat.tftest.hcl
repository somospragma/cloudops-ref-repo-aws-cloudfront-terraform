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

run "default_sin_trusted_key_groups" {
  command = plan

  assert {
    condition     = toset(keys(aws_cloudfront_distribution.cloudfront)) == toset(["site"])
    error_message = "Debe planificarse exactamente la distribución 'site'."
  }

  assert {
    condition     = alltrue([for b in aws_cloudfront_distribution.cloudfront["site"].ordered_cache_behavior : try(length(b.trusted_key_groups), 0) == 0])
    error_message = "Sin trusted_key_groups configurado, ningún comportamiento ordenado debe exigir firma."
  }
}
