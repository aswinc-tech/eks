# EKS Node Group Configuration
# This file creates an EKS managed node group with the specified configuration

# EKS Managed Node Group
resource "aws_eks_node_group" "main" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${var.project_name}-${var.environment}-node-group"
  node_role_arn   = aws_iam_role.eks_node_group_role.arn
  subnet_ids      = var.node_group_subnet_ids

  # Scaling configuration
  scaling_config {
    desired_size = var.node_group_desired_size
    max_size     = var.node_group_max_size
    min_size     = var.node_group_min_size
  }

  # Update configuration
  update_config {
    max_unavailable = var.node_group_max_unavailable
  }

  # Instance configuration
  capacity_type  = var.node_group_capacity_type
  instance_types = var.node_group_instance_types
  ami_type       = var.node_group_ami_type
  disk_size      = var.node_group_disk_size

  # Remote access configuration (optional)
  dynamic "remote_access" {
    for_each = var.node_group_key_name != "" ? [1] : []
    content {
      ec2_ssh_key               = var.node_group_key_name
      source_security_group_ids = var.node_group_ssh_security_groups
    }
  }

  # Launch template configuration (optional)
  dynamic "launch_template" {
    for_each = var.node_group_use_launch_template ? [1] : []
    content {
      name    = aws_launch_template.node_group[0].name
      version = aws_launch_template.node_group[0].latest_version
    }
  }

  # Labels
  labels = merge(
    var.node_group_labels,
    {
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )

  # Taints
  dynamic "taint" {
    for_each = var.node_group_taints
    content {
      key    = taint.value.key
      value  = taint.value.value
      effect = taint.value.effect
    }
  }

  # Tags
  tags = merge(
    var.additional_tags,
    {
      Name        = "${var.project_name}-${var.environment}-node-group"
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )

  # Ensure that IAM Role permissions are created before and deleted after EKS Node Group handling.
  # Otherwise, EKS will not be able to properly delete EC2 Instances and Elastic Network Interfaces.
  depends_on = [
    aws_iam_role_policy_attachment.eks_worker_node_policy,
    aws_iam_role_policy_attachment.eks_cni_policy,
    aws_iam_role_policy_attachment.eks_registry_readonly,
  ]

  # Ignore changes to desired_size to allow autoscaling
  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}

# Launch Template for Node Group (optional, for advanced configurations)
resource "aws_launch_template" "node_group" {
  count = var.node_group_use_launch_template ? 1 : 0

  name_prefix   = "${var.project_name}-${var.environment}-node-group-"
  image_id      = var.node_group_ami_id
  instance_type = var.node_group_instance_types[0]
  key_name      = var.node_group_key_name

  vpc_security_group_ids = [aws_security_group.eks_nodes.id]

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size = var.node_group_disk_size
      volume_type = var.node_group_volume_type
      encrypted   = var.node_group_encrypt_volume
    }
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
    instance_metadata_tags      = "enabled"
  }

  monitoring {
    enabled = var.node_group_enable_monitoring
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    cluster_name        = aws_eks_cluster.main.name
    cluster_endpoint    = aws_eks_cluster.main.endpoint
    cluster_ca          = aws_eks_cluster.main.certificate_authority[0].data
    bootstrap_arguments = var.node_group_bootstrap_arguments
  }))

  tag_specifications {
    resource_type = "instance"
    tags = merge(
      var.additional_tags,
      {
        Name        = "${var.project_name}-${var.environment}-node-group-instance"
        Environment = var.environment
        ManagedBy   = "Terraform"
      }
    )
  }

  tags = merge(
    var.additional_tags,
    {
      Name        = "${var.project_name}-${var.environment}-node-group-lt"
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

# User data script for launch template (optional)
# This file would be created if using launch template
# user_data.sh content would be:
# #!/bin/bash
# /etc/eks/bootstrap.sh ${cluster_name} ${bootstrap_arguments}