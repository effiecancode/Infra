resource "aws_cloudfront_distribution" "api_distribution" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "API Distribution for Maisha Fiti microservices"
  default_root_object = ""
  price_class         = "PriceClass_100"  # Use only North America and Europe edge locations

  # Origin configuration for API Gateway
  origin {
    domain_name = replace(aws_apigatewayv2_api.main.api_endpoint, "https://", "")
    origin_id   = "apiGateway"
    
    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "https-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
    
    # If you need custom headers for API Gateway
    custom_header {
      name  = "X-Origin-Verify"
      value = var.origin_verify_header
    }
  }

  # Default cache behavior
  default_cache_behavior {
    allowed_methods  = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods   = ["GET", "HEAD", "OPTIONS"]
    target_origin_id = "apiGateway"
    
    forwarded_values {
      query_string = true
      headers      = ["Authorization", "Origin", "Access-Control-Request-Method", "Access-Control-Request-Headers"]
      
      cookies {
        forward = "all"
      }
    }
    
    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = 0
    default_ttl            = 0  # Don't cache API responses by default
    max_ttl                = 0
    compress               = true
  }
  
  # Geo restrictions
  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }
  
  # SSL certificate
  viewer_certificate {
    cloudfront_default_certificate = true
    # Use the following if you have a custom domain with ACM certificate
    # acm_certificate_arn = aws_acm_certificate.api_cert.arn
    # ssl_support_method = "sni-only"
    # minimum_protocol_version = "TLSv1.2_2021"
  }
  
  # Web Application Firewall integration (optional)
  # web_acl_id = aws_wafv2_web_acl.api_waf.arn
  
  tags = {
    Name        = "maisha-fiti-api-distribution"
    Environment = var.env
    Application = var.namespace
  }
}

# Output the CloudFront domain name
output "cloudfront_domain_name" {
  description = "The domain name of the CloudFront distribution"
  value       = aws_cloudfront_distribution.api_distribution.domain_name
}

# Optional: WAF for API protection
resource "aws_wafv2_web_acl" "api_waf" {
  name        = "api-protection"
  description = "WAF rules for API protection"
  scope       = "CLOUDFRONT"

  default_action {
    allow {}
  }

  # Example rule: Rate limiting
  rule {
    name     = "RateLimit"
    priority = 1

    action {
      block {}
    }

    statement {
      rate_based_statement {
        limit              = 1000
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "RateLimit"
      sampled_requests_enabled   = true
    }
  }

  # Example rule: Block common SQL injection patterns
  rule {
    name     = "SQLiRule"
    priority = 2

    action {
      block {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesSQLiRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "SQLiRule"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "ApiWaf"
    sampled_requests_enabled   = true
  }
}