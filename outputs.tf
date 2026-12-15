output "cloudfront_info" {
  value = {
    for name, cloudfront in aws_cloudfront_distribution.cloudfront : name => {
      "domain_name" : cloudfront.domain_name,
      "cloudfront_id" : cloudfront.id,
      "cloudfront_arn" : cloudfront.arn
    }
  }
}

output "oac_lambda_info" {
  description = "IDs y ARNs de los Origin Access Control de los orígenes Lambda, con clave <cloudfront>-<lambda_origin>"
  value = {
    for key, oac in aws_cloudfront_origin_access_control.oac_lambda : key => {
      "oac_id" : oac.id,
      "oac_arn" : oac.arn
    }
  }
}

output "cache_policy_ids" {
  description = "ID de cada política de caché creada, por clave de cache_policies"
  value       = { for k, p in aws_cloudfront_cache_policy.this : k => p.id }
}

output "origin_request_policy_ids" {
  description = "ID de cada política de petición al origen creada, por clave de origin_request_policies"
  value       = { for k, p in aws_cloudfront_origin_request_policy.this : k => p.id }
}

output "response_headers_policy_ids" {
  description = "ID de cada política de encabezados de respuesta creada, por clave de response_headers_policies"
  value       = { for k, p in aws_cloudfront_response_headers_policy.this : k => p.id }
}

output "function_arns" {
  description = "ARN de cada CloudFront Function creada, por clave de functions"
  value       = { for k, f in aws_cloudfront_function.this : k => f.arn }
}

