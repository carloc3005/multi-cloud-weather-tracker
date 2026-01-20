# AWS provider
provider "aws" {
  access_key = var.aws_access_key
  secret_key = var.aws_secret_key
  region     = "us-west-2"
}

# AWS provider for us-east-1 (required for CloudFront certificates)
provider "aws" {
  alias      = "us_east_1"
  access_key = var.aws_access_key
  secret_key = var.aws_secret_key
  region     = "us-east-1"
}

# Azure provider
provider "azurerm" {
  client_id       = var.azure_client_id
  client_secret   = var.azure_client_secret
  subscription_id = var.azure_subscription_id
  tenant_id       = var.azure_tenant_id
  features {}
}

# ====================
# AWS S3 CONFIGURATION
# ====================

# S3 bucket for custom domain website hosting
resource "aws_s3_bucket" "website_root" {
  bucket = "carloaws.live"

  tags = {
    Name        = "Weather Tracker App - Custom Domain"
    Environment = "Production"
    ManagedBy   = "Terraform"
  }
}

# S3 bucket for www subdomain
resource "aws_s3_bucket" "website_www" {
  bucket = "www.carloaws.live"

  tags = {
    Name        = "Weather Tracker App - WWW Subdomain"
    Environment = "Production"
    ManagedBy   = "Terraform"
  }
}

# Enable static website hosting for root domain
resource "aws_s3_bucket_website_configuration" "website_root" {
  bucket = aws_s3_bucket.website_root.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

# Enable static website hosting for www (redirect to root)
resource "aws_s3_bucket_website_configuration" "website_www" {
  bucket = aws_s3_bucket.website_www.id

  redirect_all_requests_to {
    host_name = "carloaws.live"
    protocol  = "http"
  }
}

# Allow public access to root domain bucket
resource "aws_s3_bucket_public_access_block" "public_access_root" {
  bucket = aws_s3_bucket.website_root.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# Allow public access to www bucket
resource "aws_s3_bucket_public_access_block" "public_access_www" {
  bucket = aws_s3_bucket.website_www.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# Bucket policy for public read access (root domain)
resource "aws_s3_bucket_policy" "bucket_policy_root" {
  bucket = aws_s3_bucket.website_root.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.website_root.arn}/*"
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.public_access_root]
}

# Upload index.html
resource "aws_s3_object" "website_index" {
  bucket       = aws_s3_bucket.website_root.id
  key          = "index.html"
  source       = "website/index.html"
  content_type = "text/html"
  etag         = filemd5("website/index.html")
}

# Upload styles.css
resource "aws_s3_object" "website_style" {
  bucket       = aws_s3_bucket.website_root.id
  key          = "styles.css"
  source       = "website/styles.css"
  content_type = "text/css"
  etag         = filemd5("website/styles.css")
}

# Upload script.js
resource "aws_s3_object" "website_script" {
  bucket       = aws_s3_bucket.website_root.id
  key          = "script.js"
  source       = "website/script.js"
  content_type = "application/javascript"
  etag         = filemd5("website/script.js")
}

# Upload assets folder (images, etc.)
resource "aws_s3_object" "website_assets" {
  for_each = fileset("website/assets", "**")

  bucket = aws_s3_bucket.website_root.id
  key    = "assets/${each.value}"
  source = "website/assets/${each.value}"
  etag   = filemd5("website/assets/${each.value}")
}

# Keep old bucket for reference (can be removed later)
resource "aws_s3_bucket" "weather_app" {
  bucket = "carloc-weather-tracker-2026-app-bucket"

  tags = {
    Name        = "Weather Tracker App - Old"
    Environment = "Production"
    ManagedBy   = "Terraform"
  }
}

# Enable static website hosting (old bucket)
resource "aws_s3_bucket_website_configuration" "weather_app" {
  bucket = aws_s3_bucket.weather_app.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

# Allow public access to the bucket (old)
resource "aws_s3_bucket_public_access_block" "public_access" {
  bucket = aws_s3_bucket.weather_app.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# Bucket policy for public read access (old)
resource "aws_s3_bucket_policy" "bucket_policy" {
  bucket = aws_s3_bucket.weather_app.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.weather_app.arn}/*"
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.public_access]
}

# ====================
# AWS ROUTE 53 DNS
# ====================

# Create a hosted zone for the domain
resource "aws_route53_zone" "main" {
  name = "carloaws.live"
}

# ====================
# AWS ACM CERTIFICATE
# ====================

# Request ACM certificate for the domain (in us-west-2 for S3)
resource "aws_acm_certificate" "cert" {
  domain_name       = "carloaws.live"
  validation_method = "DNS"
  
  subject_alternative_names = [
    "*.carloaws.live"  # Wildcard for subdomains like www.carloaws.live
  ]

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "carloaws.live certificate - us-west-2"
  }
}

# Request ACM certificate for CloudFront (MUST be in us-east-1)
resource "aws_acm_certificate" "cert_cloudfront" {
  provider          = aws.us_east_1
  domain_name       = "carloaws.live"
  validation_method = "DNS"
  
  subject_alternative_names = [
    "*.carloaws.live"  # Wildcard for subdomains like www.carloaws.live
  ]

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "carloaws.live certificate - us-east-1 for CloudFront"
  }
}

# Create Route 53 records for certificate validation
resource "aws_route53_record" "cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.cert.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = aws_route53_zone.main.zone_id
}

# Create Route 53 records for CloudFront certificate validation
# (Same DNS validation records work for both regions)
resource "aws_route53_record" "cert_validation_cloudfront" {
  for_each = {
    for dvo in aws_acm_certificate.cert_cloudfront.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = aws_route53_zone.main.zone_id
}

# Wait for certificate validation to complete
# Commented out to speed up deployment - validation happens automatically
# resource "aws_acm_certificate_validation" "cert" {
#   certificate_arn         = aws_acm_certificate.cert.arn
#   validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
# }

# ====================
# HEALTH CHECKS FOR FAILOVER
# ====================

# AWS (Primary) Health Check
resource "aws_route53_health_check" "aws_health_check" {
  type              = "HTTPS"
  fqdn              = "d3shogre0h086l.cloudfront.net"
  port              = 443
  request_interval  = 30
  failure_threshold = 3
}

# Azure (Secondary) Health Check
resource "aws_route53_health_check" "azure_health_check" {
  type              = "HTTPS"
  fqdn              = "carlocdn-endpoint-hzdnheh8b8l8euha.z03.azurefd.net"
  port              = 443
  request_interval  = 30
  failure_threshold = 3
}

# ====================
# ROUTE 53 FAILOVER RECORDS
# ====================

# TXT record for Azure Front Door domain validation
resource "aws_route53_record" "azure_domain_validation" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "_dnsauth.www.carloaws.live"
  type    = "TXT"
  ttl     = 300
  records = ["_4yyce2en6mk16rke8ugwm7of62b7jzw"]
}

# Primary Record (AWS - CloudFront)
resource "aws_route53_record" "primary" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "carloaws.live"
  type    = "A"

  alias {
    name                   = "d3shogre0h086l.cloudfront.net"
    zone_id                = "Z2FDTNDATAQYW2"  # CloudFront's hosted zone ID
    evaluate_target_health = true
  }

  failover_routing_policy {
    type = "PRIMARY"
  }

  set_identifier  = "primary"
  health_check_id = aws_route53_health_check.aws_health_check.id
}

# Secondary Record (Azure - Front Door CDN)
resource "aws_route53_record" "secondary" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "www.carloaws.live"
  type    = "CNAME"

  records = ["carlocdn-endpoint-hzdnheh8b8l8euha.z03.azurefd.net"]

  ttl = 300

  failover_routing_policy {
    type = "SECONDARY"
  }

  set_identifier  = "secondary"
  health_check_id = aws_route53_health_check.azure_health_check.id
}

# ====================
# AZURE CONFIGURATION
# ====================

# Define Resource Group
resource "azurerm_resource_group" "rg" {
  name     = "rg-static-website"
  location = "West US 2"
}

# Define Storage Account with Static Website
resource "azurerm_storage_account" "storage" {
  name                     = "carlocstorage2026"
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  static_website {
    index_document = "index.html"
  }
}

# Upload index.html to Azure
resource "azurerm_storage_blob" "azure_index" {
  name                   = "index.html"
  storage_account_name   = azurerm_storage_account.storage.name
  storage_container_name = "$web"
  type                   = "Block"
  content_type           = "text/html"
  source                 = "website/index.html"
}

# Upload styles.css to Azure
resource "azurerm_storage_blob" "azure_style" {
  name                   = "styles.css"
  storage_account_name   = azurerm_storage_account.storage.name
  storage_container_name = "$web"
  type                   = "Block"
  content_type           = "text/css"
  source                 = "website/styles.css"
}

# Upload script.js to Azure
resource "azurerm_storage_blob" "azure_script" {
  name                   = "script.js"
  storage_account_name   = azurerm_storage_account.storage.name
  storage_container_name = "$web"
  type                   = "Block"
  content_type           = "application/javascript"
  source                 = "website/script.js"
}

# Upload assets to Azure
resource "azurerm_storage_blob" "azure_assets" {
  for_each = fileset("website/assets", "**")

  name                   = "assets/${each.value}"
  storage_account_name   = azurerm_storage_account.storage.name
  storage_container_name = "$web"
  type                   = "Block"
  source                 = "website/assets/${each.value}"
}

# ====================
# OUTPUTS
# ====================

# Route 53 nameservers
output "route53_nameservers" {
  value       = aws_route53_zone.main.name_servers
  description = "Update these nameservers at your domain registrar"
}

# AWS S3 website URL
output "aws_website_url" {
  value       = "http://${aws_s3_bucket.weather_app.id}.s3-website-${aws_s3_bucket.weather_app.region}.amazonaws.com"
  description = "AWS S3 Static Website URL"
}

# Azure static website URL
output "azure_website_url" {
  value       = azurerm_storage_account.storage.primary_web_endpoint
  description = "Azure Static Website URL"
}