# Variables for EKS Cluster Configuration

# Basic Configuration
variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "lrndevops"
}

variable "owner" {
  description = "Owner of the resources"
  type        = string
  default     = "DevOps-Team"
}

# VPC Configuration (from existing VPC)
variable "vpc_id" {
  description = "ID of the VPC where EKS cluster will be created"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

# EKS Cluster Configuration
variable "kubernetes_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
  default     = "1.28"
}

variable "cluster_endpoint_private_access" {
  description = "Enable private API server endpoint"
  type        = bool
  default     = true
}

variable "cluster_endpoint_public_access" {
  description = "Enable public API server endpoint"
  type        = bool
  default     = true
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "List of CIDR blocks that can access the public API server endpoint"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

# Cluster Logging
variable "cluster_log_types" {
  description = "List of EKS cluster log types to enable"
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "cluster_log_retention_days" {
  description = "Number of days to retain cluster logs"
  type        = number
  default     = 7
}

# Cluster Encryption
variable "cluster_encryption_config_enabled" {
  description = "Enable encryption at rest for EKS cluster"
  type        = bool
  default     = false
}

variable "cluster_encryption_config_kms_key_id" {
  description = "KMS key ID for cluster encryption"
  type        = string
  default     = ""
}

variable "cluster_encryption_config_resources" {
  description = "Resources to encrypt"
  type        = list(string)
  default     = ["secrets"]
}

variable "create_kms_key" {
  description = "Create a new KMS key for cluster encryption"
  type        = bool
  default     = false
}

variable "kms_key_deletion_window" {
  description = "KMS key deletion window in days"
  type        = number
  default     = 7
}

variable "kms_key_enable_rotation" {
  description = "Enable KMS key rotation"
  type        = bool
  default     = true
}

# EKS Add-ons
variable "enable_vpc_cni_addon" {
  description = "Enable VPC CNI addon"
  type        = bool
  default     = true
}

variable "vpc_cni_addon_version" {
  description = "Version of VPC CNI addon"
  type        = string
  default     = null
}

variable "vpc_cni_service_account_role_arn" {
  description = "Service account role ARN for VPC CNI"
  type        = string
  default     = null
}

variable "enable_coredns_addon" {
  description = "Enable CoreDNS addon"
  type        = bool
  default     = true
}

variable "coredns_addon_version" {
  description = "Version of CoreDNS addon"
  type        = string
  default     = null
}

variable "enable_kube_proxy_addon" {
  description = "Enable kube-proxy addon"
  type        = bool
  default     = true
}

variable "kube_proxy_addon_version" {
  description = "Version of kube-proxy addon"
  type        = string
  default     = null
}

variable "enable_ebs_csi_addon" {
  description = "Enable EBS CSI driver addon"
  type        = bool
  default     = true
}

variable "ebs_csi_addon_version" {
  description = "Version of EBS CSI driver addon"
  type        = string
  default     = null
}

variable "ebs_csi_service_account_role_arn" {
  description = "Service account role ARN for EBS CSI driver"
  type        = string
  default     = null
}

variable "addon_resolve_conflicts" {
  description = "How to resolve parameter value conflicts for EKS add-ons"
  type        = string
  default     = "OVERWRITE"
  
  validation {
    condition = contains([
      "NONE", "OVERWRITE", "PRESERVE"
    ], var.addon_resolve_conflicts)
    error_message = "addon_resolve_conflicts must be one of: NONE, OVERWRITE, PRESERVE."
  }
}

# IRSA (IAM Roles for Service Accounts)
variable "enable_irsa" {
  description = "Enable IRSA (IAM Roles for Service Accounts)"
  type        = bool
  default     = true
}

# Load Balancer Controller
variable "create_load_balancer_controller_role" {
  description = "Create IAM role for AWS Load Balancer Controller"
  type        = bool
  default     = true
}

# Security Group Configuration
variable "allow_alb_ingress" {
  description = "Allow ALB to access EKS nodes"
  type        = bool
  default     = true
}

variable "alb_ingress_cidrs" {
  description = "CIDR blocks allowed for ALB ingress"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "enable_ssh_access" {
  description = "Enable SSH access to EKS nodes"
  type        = bool
  default     = false
}

variable "ssh_access_cidrs" {
  description = "CIDR blocks allowed for SSH access"
  type        = list(string)
  default     = []
}

variable "custom_alb_ports" {
  description = "Custom ports for ALB"
  type        = list(number)
  default     = []
}

variable "create_nlb_security_group" {
  description = "Create security group for NLB"
  type        = bool
  default     = false
}

variable "nlb_tcp_ports" {
  description = "TCP ports for NLB"
  type        = list(number)
  default     = []
}

variable "nlb_udp_ports" {
  description = "UDP ports for NLB"
  type        = list(number)
  default     = []
}

# Domain Configuration
variable "domain_name" {
  description = "Domain name for the application (e.g., lrndevops.info)"
  type        = string
  default     = "lrndevops.info"
}

variable "create_route53_records" {
  description = "Create Route53 records for the domain"
  type        = bool
  default     = false
}

variable "route53_zone_id" {
  description = "Route53 hosted zone ID"
  type        = string
  default     = ""
}

variable "create_k8s_api_alias" {
  description = "Create additional k8s.domain alias for EKS API server"
  type        = bool
  default     = false
}

# Monitoring and Observability
variable "enable_cloudwatch_container_insights" {
  description = "Enable CloudWatch Container Insights"
  type        = bool
  default     = true
}

variable "enable_prometheus_monitoring" {
  description = "Enable Prometheus monitoring"
  type        = bool
  default     = false
}

# Network Configuration
variable "cluster_service_ipv4_cidr" {
  description = "CIDR block for Kubernetes service IPs"
  type        = string
  default     = null
}

variable "cluster_ip_family" {
  description = "IP family for the cluster (ipv4 or ipv6)"
  type        = string
  default     = "ipv4"
}

# Tags
variable "additional_tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}

# Node Group Configuration
variable "node_group_subnet_ids" {
  description = "List of subnet IDs where the EKS node group will be placed"
  type        = list(string)
  default     = []
}

variable "node_group_desired_size" {
  description = "Desired number of worker nodes"
  type        = number
  default     = 3
}

variable "node_group_max_size" {
  description = "Maximum number of worker nodes"
  type        = number
  default     = 6
}

variable "node_group_min_size" {
  description = "Minimum number of worker nodes"
  type        = number
  default     = 1
}

variable "node_group_max_unavailable" {
  description = "Maximum number of nodes unavailable during update"
  type        = number
  default     = 1
}

variable "node_group_capacity_type" {
  description = "Type of capacity associated with the EKS Node Group. Valid values: ON_DEMAND, SPOT"
  type        = string
  default     = "ON_DEMAND"
  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.node_group_capacity_type)
    error_message = "Capacity type must be either ON_DEMAND or SPOT."
  }
}

variable "node_group_instance_types" {
  description = "List of instance types associated with the EKS Node Group"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_group_ami_type" {
  description = "Type of Amazon Machine Image (AMI) associated with the EKS Node Group"
  type        = string
  default     = "AL2_x86_64"
  validation {
    condition = contains([
      "AL2_x86_64", "AL2_x86_64_GPU", "AL2_ARM_64", 
      "CUSTOM", "BOTTLEROCKET_ARM_64", "BOTTLEROCKET_x86_64"
    ], var.node_group_ami_type)
    error_message = "AMI type must be one of the supported types."
  }
}

variable "node_group_disk_size" {
  description = "Disk size in GiB for worker nodes"
  type        = number
  default     = 20
}

variable "node_group_key_name" {
  description = "EC2 Key Pair name for SSH access to worker nodes"
  type        = string
  default     = ""
}

variable "node_group_ssh_security_groups" {
  description = "List of security group IDs allowed for SSH access"
  type        = list(string)
  default     = []
}

variable "node_group_use_launch_template" {
  description = "Whether to use launch template for node group"
  type        = bool
  default     = false
}

variable "node_group_labels" {
  description = "Key-value mapping of Kubernetes labels for the node group"
  type        = map(string)
  default     = {}
}

variable "node_group_taints" {
  description = "List of Kubernetes taints to apply to the node group"
  type = list(object({
    key    = string
    value  = string
    effect = string
  }))
  default = []
}

variable "node_group_ami_id" {
  description = "AMI ID for the launch template (only used if use_launch_template is true)"
  type        = string
  default     = ""
}

variable "node_group_volume_type" {
  description = "EBS volume type for worker nodes"
  type        = string
  default     = "gp3"
}

variable "node_group_encrypt_volume" {
  description = "Whether to encrypt the EBS volume"
  type        = bool
  default     = true
}

variable "node_group_enable_monitoring" {
  description = "Enable detailed monitoring for worker nodes"
  type        = bool
  default     = true
}

variable "node_group_bootstrap_arguments" {
  description = "Additional arguments to pass to the bootstrap script"
  type        = string
  default     = ""
}