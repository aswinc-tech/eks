# EKS Cluster Configuration for lrndevops.info
# This configuration creates an EKS cluster ready for production workloads

# Basic Configuration
aws_region   = "us-east-1"
environment  = "dev"
project_name = "lrndevops"
owner        = "DevOps-Team"

# VPC Configuration (from existing VPC)
# NOTE: Update vpc_id with actual VPC ID from your VPC module output
vpc_id   = "vpc-05b3777727a3ca594"
vpc_cidr = "10.0.0.0/16"

# EKS Cluster Configuration
kubernetes_version = "1.28"

# API Server Endpoint Access
# PRIVATE ONLY: Access only via VPC Interface Endpoint
cluster_endpoint_private_access = true
cluster_endpoint_public_access  = false

# Public access disabled - using VPC Interface Endpoint for cross-VPC access
cluster_endpoint_public_access_cidrs = ["0.0.0.0/0"]

# Cluster Logging (Enable for production monitoring)
cluster_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
cluster_log_retention_days = 7

# Cluster Encryption (Disable for dev, enable for prod)
cluster_encryption_config_enabled = false
create_kms_key                    = false

# EKS Add-ons (Essential for cluster functionality)
enable_vpc_cni_addon    = true
enable_coredns_addon    = true
enable_kube_proxy_addon = true
enable_ebs_csi_addon    = true

# Addon conflict resolution
addon_resolve_conflicts = "OVERWRITE"

# IRSA (IAM Roles for Service Accounts) - CRITICAL for modern EKS
enable_irsa = true

# AWS Load Balancer Controller - CRITICAL for ALB/NLB integration
create_load_balancer_controller_role = true

# Security Group Configuration
allow_alb_ingress  = true
alb_ingress_cidrs  = ["10.0.0.0/16"]
enable_ssh_access  = false
ssh_access_cidrs   = []

# Custom ports for ALB (add if needed)
custom_alb_ports = []

# Network Load Balancer (enable if needed)
create_nlb_security_group = false
nlb_tcp_ports            = []
nlb_udp_ports            = []

# Domain Configuration for lrndevops.info
domain_name              = "lrndevops.info"
create_route53_records   = true   # Enable Route53 records for EKS cluster
create_k8s_api_alias     = true   # Create additional k8s.lrndevops.info alias
route53_zone_id          = ""     # Will be auto-discovered using data source

# Monitoring and Observability
enable_cloudwatch_container_insights = true
enable_prometheus_monitoring         = false

# Network Configuration (optional advanced settings)
cluster_service_ipv4_cidr = null  # Use default
cluster_ip_family         = "ipv4"

# Additional Tags
additional_tags = {
  "Project"     = "LrnDevOps"
  "Environment" = "Development"
  "Purpose"     = "Learning-Platform"
}

# Node Group Configuration
# Private subnet IDs from VPC (created by vpc module)
node_group_subnet_ids = [
  "subnet-08bd90a7cea157b8a",  # lrndevops-dev-private-subnet-1 (us-east-1a)
  "subnet-01565012337078c57"   # lrndevops-dev-private-subnet-2 (us-east-1b)
]

# Node Group Scaling
node_group_desired_size     = 3
node_group_max_size         = 6
node_group_min_size         = 1
node_group_max_unavailable  = 1

# Node Group Instance Configuration
node_group_capacity_type   = "ON_DEMAND"
node_group_instance_types  = ["t3.medium"]
node_group_ami_type        = "AL2_x86_64"
node_group_disk_size       = 20

# Node Group Access (optional)
node_group_key_name              = ""    # Add EC2 key pair name for SSH access if needed
node_group_ssh_security_groups   = []    # Add security group IDs for SSH access if needed

# Advanced Node Group Configuration (optional)
node_group_use_launch_template = false
node_group_labels = {
  "Environment" = "dev"
  "NodeGroup"   = "primary"
}
node_group_taints = []

# Node Group Storage and Monitoring
node_group_volume_type        = "gp3"
node_group_encrypt_volume     = true
node_group_enable_monitoring  = true
node_group_bootstrap_arguments = ""