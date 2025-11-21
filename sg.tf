# Security Groups for EKS Cluster
# These security groups provide additional controls beyond the default EKS security groups

# Additional Security Group for EKS Cluster (supplementary to default)
resource "aws_security_group" "eks_cluster_additional" {
  name_prefix = "${var.project_name}-${var.environment}-eks-cluster-additional-"
  vpc_id      = var.vpc_id
  description = "Additional security group for EKS cluster control plane"

  # Allow HTTPS from anywhere if public endpoint is enabled
  dynamic "ingress" {
    for_each = var.cluster_endpoint_public_access ? [1] : []
    content {
      description = "HTTPS from internet for public endpoint"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = var.cluster_endpoint_public_access_cidrs
    }
  }

  # Allow HTTPS from VPC for private endpoint access
  ingress {
    description = "HTTPS from VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Allow all outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name                                                   = "${var.project_name}-${var.environment}-eks-cluster-additional-sg"
    Environment                                           = var.environment
    ManagedBy                                             = "Terraform"
    "kubernetes.io/cluster/${var.project_name}-${var.environment}" = "owned"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Security Group for EKS Node Groups (will be used when creating node groups)
resource "aws_security_group" "eks_nodes" {
  name_prefix = "${var.project_name}-${var.environment}-eks-nodes-"
  vpc_id      = var.vpc_id
  description = "Security group for EKS worker nodes"

  # Allow nodes to communicate with each other
  ingress {
    description = "Node to node communication"
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    self        = true
  }

  # Allow nodes to communicate with each other on all ports (UDP)
  ingress {
    description = "Node to node communication UDP"
    from_port   = 0
    to_port     = 65535
    protocol    = "udp"
    self        = true
  }

  # Allow pods to communicate with the cluster API Server
  ingress {
    description     = "Allow pods to communicate with cluster API Server"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.eks_cluster_additional.id]
  }

  # Allow incoming traffic from ALB/NLB for applications
  dynamic "ingress" {
    for_each = var.allow_alb_ingress ? [1] : []
    content {
      description = "Allow traffic from ALB"
      from_port   = 30000
      to_port     = 32767
      protocol    = "tcp"
      cidr_blocks = var.alb_ingress_cidrs
    }
  }

  # Allow SSH access (if needed for debugging)
  dynamic "ingress" {
    for_each = var.enable_ssh_access ? [1] : []
    content {
      description = "SSH access"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = var.ssh_access_cidrs
    }
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name                                                   = "${var.project_name}-${var.environment}-eks-nodes-sg"
    Environment                                           = var.environment
    ManagedBy                                             = "Terraform"
    "kubernetes.io/cluster/${var.project_name}-${var.environment}" = "owned"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Security Group for ALB (Application Load Balancer)
resource "aws_security_group" "alb" {
  name_prefix = "${var.project_name}-${var.environment}-alb-"
  vpc_id      = var.vpc_id
  description = "Security group for Application Load Balancer"

  # HTTP access from internet
  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS access from internet
  ingress {
    description = "HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Custom ports for applications (if needed)
  dynamic "ingress" {
    for_each = var.custom_alb_ports
    content {
      description = "Custom application port ${ingress.value}"
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  # All outbound traffic to nodes
  egress {
    description     = "To EKS nodes"
    from_port       = 0
    to_port         = 65535
    protocol        = "tcp"
    security_groups = [aws_security_group.eks_nodes.id]
  }

  # All outbound traffic to internet (for health checks, etc.)
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name                                                   = "${var.project_name}-${var.environment}-alb-sg"
    Environment                                           = var.environment
    ManagedBy                                             = "Terraform"
    "kubernetes.io/cluster/${var.project_name}-${var.environment}" = "owned"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Security Group for NLB (Network Load Balancer)
resource "aws_security_group" "nlb" {
  count = var.create_nlb_security_group ? 1 : 0
  
  name_prefix = "${var.project_name}-${var.environment}-nlb-"
  vpc_id      = var.vpc_id
  description = "Security group for Network Load Balancer"

  # NLB doesn't filter traffic, but we create this for target group health checks
  # Custom TCP ports for applications
  dynamic "ingress" {
    for_each = var.nlb_tcp_ports
    content {
      description = "TCP port ${ingress.value} for NLB"
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  # Custom UDP ports for applications
  dynamic "ingress" {
    for_each = var.nlb_udp_ports
    content {
      description = "UDP port ${ingress.value} for NLB"
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "udp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  # All outbound traffic
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name                                                   = "${var.project_name}-${var.environment}-nlb-sg"
    Environment                                           = var.environment
    ManagedBy                                             = "Terraform"
    "kubernetes.io/cluster/${var.project_name}-${var.environment}" = "owned"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Additional security group rule to allow ALB to reach nodes
resource "aws_security_group_rule" "alb_to_nodes" {
  type                     = "ingress"
  from_port                = 30000
  to_port                  = 32767
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.alb.id
  security_group_id        = aws_security_group.eks_nodes.id
  description              = "Allow ALB to reach EKS nodes"
}

# Additional security group rule to allow cluster to reach nodes on kubelet port
resource "aws_security_group_rule" "cluster_to_nodes_kubelet" {
  type                     = "ingress"
  from_port                = 10250
  to_port                  = 10250
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.eks_cluster_additional.id
  security_group_id        = aws_security_group.eks_nodes.id
  description              = "Allow cluster to communicate with nodes kubelet"
}

# Additional security group rule to allow cluster to reach nodes on extended port range
resource "aws_security_group_rule" "cluster_to_nodes_extended" {
  type                     = "ingress"
  from_port                = 1025
  to_port                  = 65535
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.eks_cluster_additional.id
  security_group_id        = aws_security_group.eks_nodes.id
  description              = "Allow cluster to communicate with nodes on extended port range"
}