#!/bin/bash
# EKS Node Group User Data Script
# This script bootstraps the EC2 instance to join the EKS cluster

# Bootstrap the node to join the EKS cluster
/etc/eks/bootstrap.sh ${cluster_name} ${bootstrap_arguments}