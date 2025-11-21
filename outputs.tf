# Outputs for EKS Cluster Configuration

# EKS Cluster Outputs
output "cluster_id" {
  description = "ID of the EKS cluster"
  value       = aws_eks_cluster.main.id
}

output "cluster_arn" {
  description = "ARN of the EKS cluster"
  value       = aws_eks_cluster.main.arn
}

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = aws_eks_cluster.main.name
}

output "cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  value       = aws_eks_cluster.main.endpoint
}

output "cluster_version" {
  description = "Kubernetes version of the EKS cluster"
  value       = aws_eks_cluster.main.version
}

output "cluster_platform_version" {
  description = "Platform version of the EKS cluster"
  value       = aws_eks_cluster.main.platform_version
}

output "cluster_status" {
  description = "Status of the EKS cluster"
  value       = aws_eks_cluster.main.status
}

# Cluster Security and Networking
output "cluster_certificate_authority_data" {
  description = "Base64 encoded certificate data required to communicate with the cluster"
  value       = aws_eks_cluster.main.certificate_authority[0].data
}

output "cluster_security_group_id" {
  description = "Security group ID attached to the EKS cluster"
  value       = aws_eks_cluster.main.vpc_config[0].cluster_security_group_id
}

output "cluster_primary_security_group_id" {
  description = "The cluster primary security group ID created by EKS"
  value       = aws_eks_cluster.main.vpc_config[0].cluster_security_group_id
}

output "cluster_additional_security_group_id" {
  description = "Additional security group ID created for the cluster"
  value       = aws_security_group.eks_cluster_additional.id
}

# OIDC Provider
output "cluster_oidc_issuer_url" {
  description = "The URL on the EKS cluster OIDC Issuer"
  value       = try(aws_eks_cluster.main.identity[0].oidc[0].issuer, null)
}

output "oidc_provider_arn" {
  description = "ARN of the OIDC Provider for IRSA"
  value       = var.enable_irsa ? aws_iam_openid_connect_provider.cluster[0].arn : null
}

# IAM Roles
output "cluster_iam_role_name" {
  description = "IAM role name associated with EKS cluster"
  value       = aws_iam_role.eks_cluster_role.name
}

output "cluster_iam_role_arn" {
  description = "IAM role ARN associated with EKS cluster"
  value       = aws_iam_role.eks_cluster_role.arn
}

output "node_group_iam_role_name" {
  description = "IAM role name for EKS node groups"
  value       = aws_iam_role.eks_node_group_role.name
}

output "node_group_iam_role_arn" {
  description = "IAM role ARN for EKS node groups"
  value       = aws_iam_role.eks_node_group_role.arn
}

output "aws_load_balancer_controller_role_arn" {
  description = "ARN of the AWS Load Balancer Controller IAM role"
  value       = var.create_load_balancer_controller_role ? aws_iam_role.aws_load_balancer_controller[0].arn : null
}

# Security Groups
output "node_security_group_id" {
  description = "Security group ID for EKS nodes"
  value       = aws_security_group.eks_nodes.id
}

output "alb_security_group_id" {
  description = "Security group ID for ALB"
  value       = aws_security_group.alb.id
}

output "nlb_security_group_id" {
  description = "Security group ID for NLB"
  value       = var.create_nlb_security_group ? aws_security_group.nlb[0].id : null
}

# Add-ons
output "vpc_cni_addon" {
  description = "VPC CNI addon details"
  value = var.enable_vpc_cni_addon ? {
    arn           = aws_eks_addon.vpc_cni[0].arn
    version       = aws_eks_addon.vpc_cni[0].addon_version
  } : null
}

output "coredns_addon" {
  description = "CoreDNS addon details"
  value = var.enable_coredns_addon ? {
    arn           = aws_eks_addon.coredns[0].arn
    version       = aws_eks_addon.coredns[0].addon_version
  } : null
}

output "kube_proxy_addon" {
  description = "kube-proxy addon details"
  value = var.enable_kube_proxy_addon ? {
    arn           = aws_eks_addon.kube_proxy[0].arn
    version       = aws_eks_addon.kube_proxy[0].addon_version
  } : null
}

output "ebs_csi_addon" {
  description = "EBS CSI addon details"
  value = var.enable_ebs_csi_addon ? {
    arn           = aws_eks_addon.ebs_csi_driver[0].arn
    version       = aws_eks_addon.ebs_csi_driver[0].addon_version
  } : null
}

# CloudWatch Log Group
output "cloudwatch_log_group_name" {
  description = "Name of CloudWatch log group for EKS cluster logs"
  value       = length(var.cluster_log_types) > 0 ? aws_cloudwatch_log_group.eks_cluster[0].name : null
}

output "cloudwatch_log_group_arn" {
  description = "ARN of CloudWatch log group for EKS cluster logs"
  value       = length(var.cluster_log_types) > 0 ? aws_cloudwatch_log_group.eks_cluster[0].arn : null
}

# KMS Key (if encryption is enabled)
output "kms_key_id" {
  description = "KMS key ID for cluster encryption"
  value       = var.cluster_encryption_config_enabled && var.create_kms_key ? aws_kms_key.eks[0].key_id : null
}

output "kms_key_arn" {
  description = "KMS key ARN for cluster encryption"
  value       = var.cluster_encryption_config_enabled && var.create_kms_key ? aws_kms_key.eks[0].arn : null
}

# kubectl Configuration
output "kubectl_config" {
  description = "kubectl config to connect to the cluster"
  value = {
    cluster_name     = aws_eks_cluster.main.name
    endpoint         = aws_eks_cluster.main.endpoint
    region           = var.aws_region
    certificate_data = aws_eks_cluster.main.certificate_authority[0].data
  }
}

# Cluster Summary Information
output "cluster_summary" {
  description = "Summary information about the EKS cluster"
  value = {
    cluster_name                    = aws_eks_cluster.main.name
    cluster_endpoint               = aws_eks_cluster.main.endpoint
    cluster_version                = aws_eks_cluster.main.version
    cluster_status                 = aws_eks_cluster.main.status
    oidc_issuer_url                = try(aws_eks_cluster.main.identity[0].oidc[0].issuer, null)
    vpc_id                         = var.vpc_id
    private_endpoint_enabled       = var.cluster_endpoint_private_access
    public_endpoint_enabled        = var.cluster_endpoint_public_access
    irsa_enabled                   = var.enable_irsa
    load_balancer_controller_ready = var.create_load_balancer_controller_role
    encryption_enabled             = var.cluster_encryption_config_enabled
    logging_enabled                = length(var.cluster_log_types) > 0
    addons_enabled = {
      vpc_cni    = var.enable_vpc_cni_addon
      coredns    = var.enable_coredns_addon
      kube_proxy = var.enable_kube_proxy_addon
      ebs_csi    = var.enable_ebs_csi_addon
    }
  }
}

# Node Group Outputs
output "node_group_arn" {
  description = "Amazon Resource Name (ARN) of the EKS Node Group"
  value       = aws_eks_node_group.main.arn
}

output "node_group_status" {
  description = "Status of the EKS Node Group"
  value       = aws_eks_node_group.main.status
}

output "node_group_capacity_type" {
  description = "Type of capacity associated with the EKS Node Group"
  value       = aws_eks_node_group.main.capacity_type
}

output "node_group_instance_types" {
  description = "Set of instance types associated with the EKS Node Group"
  value       = aws_eks_node_group.main.instance_types
}

output "node_group_scaling_config" {
  description = "Configuration block with scaling settings"
  value = {
    desired_size = aws_eks_node_group.main.scaling_config[0].desired_size
    max_size     = aws_eks_node_group.main.scaling_config[0].max_size
    min_size     = aws_eks_node_group.main.scaling_config[0].min_size
  }
}

output "node_group_remote_access" {
  description = "Configuration block with remote access settings"
  value = length(aws_eks_node_group.main.remote_access) > 0 ? {
    ec2_ssh_key               = aws_eks_node_group.main.remote_access[0].ec2_ssh_key
    source_security_group_ids = aws_eks_node_group.main.remote_access[0].source_security_group_ids
  } : null
}

output "node_group_resources" {
  description = "List of objects containing information about underlying resources"
  value = {
    autoscaling_groups              = aws_eks_node_group.main.resources[0].autoscaling_groups
    remote_access_security_group_id = aws_eks_node_group.main.resources[0].remote_access_security_group_id
  }
}

# Route53 Outputs
output "eks_cluster_domain" {
  description = "Custom domain for EKS cluster API server"
  value       = var.create_route53_records ? "https://cluster.${var.domain_name}" : null
}

output "k8s_api_domain" {
  description = "Alternative domain for Kubernetes API server"
  value       = var.create_route53_records && var.create_k8s_api_alias ? "https://k8s.${var.domain_name}" : null
}

output "eks_environment_domain" {
  description = "Environment-specific domain for EKS cluster"
  value       = var.create_route53_records && var.environment != "prod" ? "https://${var.environment}-cluster.${var.domain_name}" : null
}

output "route53_zone_info" {
  description = "Route53 hosted zone information"
  value = var.create_route53_records ? {
    zone_id     = data.aws_route53_zone.main.zone_id
    name        = data.aws_route53_zone.main.name
    nameservers = data.aws_route53_zone.main.name_servers
  } : null
}