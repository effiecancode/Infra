module "api_gateway" {
  source = "./maishaFiti-Infra/modules/api_gateway_alb"

  apigateway_name = "maisha-fiti-api"
  env             = var.environment
  namespace       = var.namespace
  
  # Stage configuration
  stage_name        = "api"
  stage_auto_deploy = true
  
  # CORS configuration
  cors_allow_credentials = true
  cors_allow_headers     = ["Authorization", "Content-Type", "X-Requested-With", "X-Api-Key"]
  cors_allow_methods     = ["GET", "POST", "PUT", "DELETE", "OPTIONS", "HEAD", "PATCH"]
  cors_allow_origins     = ["*"]  # Restrict to specific domains in production
  
  # VPC Link configuration
  enable_vpc_link = true
  vpc_id          = module.vpc.vpc_id
  private_subnets = module.vpc.private_subnets
  
  # ALB integration - this will be the ARN of the listener created by the ingress controller
  # You'll need to get this from the ALB that's created by the ingress
  alb_listener_arn = data.aws_lb_listener.internal_alb_listener.arn
  
  # API Gateway route configuration
  route_key = "ANY /{proxy+}"
  
  # Throttling configuration
  throttling_burst_limit = 300
  throttling_rate_limit  = 150
}

# Data source to get the ALB created by the ingress controller
data "aws_lb" "internal_alb" {
  # This depends on the tags you set in the ingress annotations
  tags = {
    "kubernetes.io/cluster/${var.cluster_name}" = "owned"
    "kubernetes.io/ingress-name"                = "api-ingress"
    "kubernetes.io/namespace"                   = "microservices"
  }
  
  # Wait for the ALB to be created by the ingress controller
  depends_on = [
    kubernetes_ingress_v1.api_ingress
  ]
}

# Get the listener from the ALB
data "aws_lb_listener" "internal_alb_listener" {
  load_balancer_arn = data.aws_lb.internal_alb.arn
  port              = 80
  
  depends_on = [
    data.aws_lb.internal_alb
  ]
}

# Create the Kubernetes ingress resource using Terraform
resource "kubernetes_ingress_v1" "api_ingress" {
  metadata {
    name      = "api-ingress"
    namespace = "microservices"
    
    annotations = {
      "kubernetes.io/ingress.class"                  = "alb"
      "alb.ingress.kubernetes.io/scheme"             = "internal"
      "alb.ingress.kubernetes.io/target-type"        = "ip"
      "alb.ingress.kubernetes.io/listen-ports"       = "[{\"HTTP\": 80}]"
      "alb.ingress.kubernetes.io/healthcheck-path"   = "/health"
      "alb.ingress.kubernetes.io/success-codes"      = "200"
      "alb.ingress.kubernetes.io/tags"               = "Environment=${var.environment},Application=${var.namespace}"
      "alb.ingress.kubernetes.io/load-balancer-attributes" = "idle_timeout.timeout_seconds=60"
    }
  }
  
  spec {
    rule {
      http {
        path {
          path      = "/api/v1/service1"
          path_type = "Prefix"
          
          backend {
            service {
              name = "service1"
              port {
                number = 80
              }
            }
          }
        }
        
        path {
          path      = "/api/v1/service2"
          path_type = "Prefix"
          
          backend {
            service {
              name = "service2"
              port {
                number = 80
              }
            }
          }
        }
        
        path {
          path      = "/api/v1/auth"
          path_type = "Prefix"
          
          backend {
            service {
              name = "auth-service"
              port {
                number = 80
              }
            }
          }
        }
      }
    }
  }
}

# Variables
variable "environment" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "namespace" {
  description = "Application namespace/name"
  type        = string
  default     = "maisha-fiti"
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "origin_verify_header" {
  description = "Custom header value for origin verification"
  type        = string
  default     = "secret-value-to-be-changed"
  sensitive   = true
}