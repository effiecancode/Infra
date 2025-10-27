# API Architecture: API Gateway + Internal ALB + CloudFront

This document outlines the architecture for exposing microservices APIs through an API Gateway connected to an internal ALB created by Kubernetes ingress, with CloudFront distribution for edge caching and security.

## Architecture Overview

```
                                  ┌─────────────────┐
                                  │                 │
                                  │   CloudFront    │
                                  │  Distribution   │
                                  │                 │
                                  └────────┬────────┘
                                           │
                                           ▼
                                  ┌─────────────────┐
                                  │                 │
                                  │   API Gateway   │
                                  │                 │
                                  └────────┬────────┘
                                           │
                                           │ VPC Link
                                           │
                                           ▼
┌─────────────────────────────────────────────────────────────────────┐
│                                                                     │
│  VPC                                                                │
│                                                                     │
│  ┌─────────────────┐                                                │
│  │                 │                                                │
│  │  Internal ALB   │                                                │
│  │                 │                                                │
│  └────────┬────────┘                                                │
│           │                                                         │
│           ▼                                                         │
│  ┌─────────────────────────────────────────────────────────────┐    │
│  │                                                             │    │
│  │  EKS Cluster                                                │    │
│  │                                                             │    │
│  │  ┌─────────────┐     ┌─────────────┐     ┌─────────────┐    │    │
│  │  │             │     │             │     │             │    │    │
│  │  │  Service 1  │     │  Service 2  │     │  Service 3  │    │    │
│  │  │             │     │             │     │             │    │    │
│  │  └─────────────┘     └─────────────┘     └─────────────┘    │    │
│  │                                                             │    │
│  └─────────────────────────────────────────────────────────────┘    │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

## Components

### 1. Kubernetes Ingress (Internal ALB)
- Creates an internal Application Load Balancer
- Routes traffic to different microservices based on path
- Managed by AWS Load Balancer Controller

### 2. API Gateway
- HTTP API Gateway with VPC Link
- Connects to the internal ALB
- Provides API management capabilities:
  - Authentication
  - Rate limiting
  - Request/response transformation
  - Monitoring

### 3. CloudFront Distribution
- Edge caching for improved performance
- DDoS protection
- TLS termination
- WAF integration for additional security

## Implementation Files

1. `ingress.yaml` - Kubernetes ingress resource that creates the internal ALB
2. `api-gateway-integration.tf` - Terraform configuration for API Gateway and VPC Link
3. `cloudfront-api-distribution.tf` - CloudFront distribution configuration

## Setup Instructions

### 1. Deploy the Kubernetes Ingress

Apply the ingress.yaml file to your Kubernetes cluster:

```bash
kubectl apply -f ingress.yaml
```

This will create an internal ALB that routes traffic to your microservices.

### 2. Get the ALB Details

After the ALB is created, get its ARN and DNS name:

```bash
kubectl get ingress api-ingress -n microservices -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

### 3. Update the API Gateway Integration

Update the `alb_listener_arn` in the `api-gateway-integration.tf` file with the ARN of the ALB listener.

### 4. Deploy the Terraform Configuration

```bash
terraform init
terraform apply
```

## Security Considerations

1. **API Gateway Authentication**: Configure API keys, JWT authorizers, or Cognito user pools
2. **VPC Endpoint**: Consider using VPC endpoints for API Gateway to keep traffic within AWS network
3. **WAF Rules**: Implement WAF rules to protect against common web exploits
4. **CloudFront Security Headers**: Configure security headers in CloudFront responses
5. **Access Logging**: Enable access logging for CloudFront and API Gateway

## Monitoring and Observability

1. **CloudWatch Metrics**: Monitor API Gateway and CloudFront metrics
2. **X-Ray Tracing**: Enable X-Ray tracing for request tracking
3. **Access Logs**: Analyze access logs for usage patterns and security events
4. **CloudWatch Alarms**: Set up alarms for error rates and latency

## Cost Optimization

1. **API Gateway Caching**: Enable caching at the API Gateway level for frequently accessed resources
2. **CloudFront Price Class**: Choose appropriate price class based on your geographic needs
3. **Request Consolidation**: Optimize client applications to reduce the number of API calls

## Next Steps

1. Implement custom domain names with ACM certificates
2. Set up CI/CD pipeline for API deployment
3. Implement API versioning strategy
4. Create API documentation with OpenAPI/Swagger