# EKS Cluster Configuration
# This creates the main EKS cluster with recommended settings for production use

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
  backend "s3" {
    bucket         = "lrndevops-terraform-state-101974468082"
    key            = "eks/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "lrndevops-terraform-locks"
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = {
      Environment = var.environment
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Owner       = var.owner
    }
  }
}

# Data source to get VPC information
data "aws_vpc" "main" {
  id = var.vpc_id
}

# Data source to get private subnet information
data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [var.vpc_id]
  }
  
  filter {
    name   = "tag:Type"
    values = ["Private"]
  }
}

# Data source to get public subnet information
data "aws_subnets" "public" {
  filter {
    name   = "vpc-id"
    values = [var.vpc_id]
  }
  
  filter {
    name   = "tag:Type"
    values = ["Public"]
  }
}

# EKS Cluster
resource "aws_eks_cluster" "main" {
  name     = "${var.project_name}-${var.environment}"
  role_arn = aws_iam_role.eks_cluster_role.arn
  version  = var.kubernetes_version

  vpc_config {
    # Place cluster endpoints in private subnets for security
    subnet_ids = data.aws_subnets.private.ids
    
    # Security groups
    security_group_ids = [aws_security_group.eks_cluster_additional.id]
    
    # Endpoint configuration
    endpoint_private_access = var.cluster_endpoint_private_access
    endpoint_public_access  = var.cluster_endpoint_public_access
    
    # Restrict public access to specific CIDRs if public access is enabled
    public_access_cidrs = var.cluster_endpoint_public_access_cidrs
  }

  # Enable cluster logging
  enabled_cluster_log_types = var.cluster_log_types

  # Encryption at rest
  dynamic "encryption_config" {
    for_each = var.cluster_encryption_config_enabled ? [1] : []
    content {
      provider {
        key_arn = var.cluster_encryption_config_kms_key_id
      }
      resources = var.cluster_encryption_config_resources
    }
  }

  # Ensure IAM role permissions are created before cluster
  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy,
    aws_iam_role_policy_attachment.eks_vpc_resource_controller,
  ]

  tags = {
    Name = "${var.project_name}-${var.environment}"
    # Required for ALB ingress controller
    "kubernetes.io/cluster/${var.project_name}-${var.environment}" = "owned"
  }
}

# EKS Add-ons
resource "aws_eks_addon" "vpc_cni" {
  count = var.enable_vpc_cni_addon ? 1 : 0
  
  cluster_name             = aws_eks_cluster.main.name
  addon_name               = "vpc-cni"
  addon_version            = var.vpc_cni_addon_version
  resolve_conflicts        = var.addon_resolve_conflicts
  service_account_role_arn = var.vpc_cni_service_account_role_arn

  tags = {
    Name = "${var.project_name}-${var.environment}-vpc-cni"
  }

  depends_on = [aws_eks_cluster.main]
}

resource "aws_eks_addon" "coredns" {
  count = var.enable_coredns_addon ? 1 : 0
  
  cluster_name      = aws_eks_cluster.main.name
  addon_name        = "coredns"
  addon_version     = var.coredns_addon_version
  resolve_conflicts = var.addon_resolve_conflicts

  tags = {
    Name = "${var.project_name}-${var.environment}-coredns"
  }

  depends_on = [aws_eks_cluster.main]
}

resource "aws_eks_addon" "kube_proxy" {
  count = var.enable_kube_proxy_addon ? 1 : 0
  
  cluster_name      = aws_eks_cluster.main.name
  addon_name        = "kube-proxy"
  addon_version     = var.kube_proxy_addon_version
  resolve_conflicts = var.addon_resolve_conflicts

  tags = {
    Name = "${var.project_name}-${var.environment}-kube-proxy"
  }

  depends_on = [aws_eks_cluster.main]
}

resource "aws_eks_addon" "ebs_csi_driver" {
  count = var.enable_ebs_csi_addon ? 1 : 0
  
  cluster_name             = aws_eks_cluster.main.name
  addon_name               = "aws-ebs-csi-driver"
  addon_version            = var.ebs_csi_addon_version
  resolve_conflicts        = var.addon_resolve_conflicts
  service_account_role_arn = var.ebs_csi_service_account_role_arn

  tags = {
    Name = "${var.project_name}-${var.environment}-ebs-csi"
  }

  depends_on = [aws_eks_cluster.main]
}

# OIDC Identity Provider for the cluster (enables IRSA)
resource "aws_iam_openid_connect_provider" "cluster" {
  count = var.enable_irsa ? 1 : 0
  
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.cluster[0].certificates[0].sha1_fingerprint]
  url             = aws_eks_cluster.main.identity[0].oidc[0].issuer

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-oidc"
  }
}

# Get the OIDC issuer certificate
data "tls_certificate" "cluster" {
  count = var.enable_irsa ? 1 : 0
  url   = aws_eks_cluster.main.identity[0].oidc[0].issuer
}

# CloudWatch Log Group for EKS Cluster Logs
resource "aws_cloudwatch_log_group" "eks_cluster" {
  count = length(var.cluster_log_types) > 0 ? 1 : 0
  
  name              = "/aws/eks/${var.project_name}-${var.environment}/cluster"
  retention_in_days = var.cluster_log_retention_days

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-logs"
  }
}

# KMS Key for EKS Cluster Encryption (if encryption is enabled)
resource "aws_kms_key" "eks" {
  count = var.cluster_encryption_config_enabled && var.create_kms_key ? 1 : 0
  
  description             = "EKS Cluster ${var.project_name}-${var.environment} encryption key"
  deletion_window_in_days = var.kms_key_deletion_window
  enable_key_rotation     = var.kms_key_enable_rotation

  tags = {
    Name = "${var.project_name}-${var.environment}-eks-kms"
  }
}

resource "aws_kms_alias" "eks" {
  count = var.cluster_encryption_config_enabled && var.create_kms_key ? 1 : 0
  
  name          = "alias/${var.project_name}-${var.environment}-eks"
  target_key_id = aws_kms_key.eks[0].key_id
}