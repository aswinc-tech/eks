# Route53 Configuration for EKS Cluster Custom Domain
# This file creates DNS records for the EKS cluster using existing hosted zone

# Data source to get existing Route53 hosted zone
data "aws_route53_zone" "main" {
  name         = var.domain_name
  private_zone = false
}

# CNAME record for EKS cluster API server
resource "aws_route53_record" "eks_cluster" {
  count   = var.create_route53_records ? 1 : 0
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "api-cluster.${var.domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = [replace(aws_eks_cluster.main.endpoint, "https://", "")]
}

# Optional: CNAME record for Kubernetes API (alternative name)
resource "aws_route53_record" "k8s_api" {
  count   = var.create_route53_records && var.create_k8s_api_alias ? 1 : 0
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "k8s.${var.domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = [replace(aws_eks_cluster.main.endpoint, "https://", "")]
}

# Optional: CNAME record for development cluster (if needed for multi-environment)
resource "aws_route53_record" "eks_cluster_env" {
  count   = var.create_route53_records && var.environment != "prod" ? 1 : 0
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "${var.environment}-cluster.${var.domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = [replace(aws_eks_cluster.main.endpoint, "https://", "")]
}