# main.tf

# Cấu hình các providers và đảm bảo sử dụng phiên bản mới nhất
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}


# Provider AWS
provider "aws" {
  region = var.aws_region
}

# Sử dụng Data Source để lấy thông tin VPC đã có sẵn
data "aws_vpc" "devops-vpc" {
  id = var.vpc_id
}

# Sử dụng Data Source để lấy thông tin các subnets đã có sẵn
data "aws_subnets" "devops-vpc" {
  filter {
    name   = "vpc-id"
    values = [var.vpc_id]
  }

  tags = {
    # Sử dụng các tags để lọc ra các private subnets mong muốn
    "purpose" = "eks-private"
  }
}

# # Role for the EKS control plane
# resource "aws_iam_role" "eks_cluster_role" {
#   name = "${var.cluster_name}-cluster-role"

#   assume_role_policy = jsonencode({
#     Version = "2012-10-17"
#     Statement = [
#       {
#         Effect = "Allow"
#         Principal = {
#           Service = "eks.amazonaws.com"
#         }
#         Action = "sts:AssumeRole"
#       }
#     ]
#   })
# }

# # Attach the EKS cluster policy
# resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
#   role       = aws_iam_role.eks_cluster_role.name
#   policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
# }

# # Role for EKS worker nodes (EC2 instances)
# resource "aws_iam_role" "eks_node_role" {
#   name = "${var.cluster_name}-node-role"

#   assume_role_policy = jsonencode({
#     Version = "2012-10-17"
#     Statement = [
#       {
#         Effect = "Allow"
#         Principal = {
#           Service = "ec2.amazonaws.com"
#         }
#         Action = "sts:AssumeRole"
#       }
#     ]
#   })
# }

# # Attach the required AWS managed policies
# resource "aws_iam_role_policy_attachment" "node_policies" {
#   for_each = toset([
#     "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
#     "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
#     "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly",
#   ])

#   role       = aws_iam_role.eks_node_role.name
#   policy_arn = each.value
# }

# Tạo cụm EKS với module EKS
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = "Triet-test-esk"
  kubernetes_version = "1.34"

  addons = {
    coredns = {}
    eks-pod-identity-agent = {
      before_compute = true
    }
    kube-proxy = {}
    vpc-cni = {
      before_compute = true
    }
  }

  # Optional
  endpoint_public_access = true

  # Optional: Adds the current caller identity as an administrator via cluster access entry
  enable_cluster_creator_admin_permissions = true

  vpc_id                   = var.vpc_id
  subnet_ids               = data.aws_subnets.devops-vpc.ids
  control_plane_subnet_ids = data.aws_subnets.devops-vpc.ids

  # EKS Managed Node Group(s)
  eks_managed_node_groups = {
    Triet_example = {
      # Starting on 1.30, AL2023 is the default AMI type for EKS managed node groups
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = ["t3.medium"]

      min_size     = 2
      max_size     = 10
      desired_size = 2
    }
  }

  tags = {
    Environment = "dev"
    Terraform   = "true"
  }
}
# Không tạo kubeconfig bằng Terraform
# Sau khi `terraform apply` hoàn tất, chạy lệnh:
# `aws eks update-kubeconfig --name <cluster_name> --region <aws_region>`
