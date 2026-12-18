
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "20.37.0"

  cluster_name    = var.cluster_name
  cluster_version = var.kubernetes_version

  # EKS API access
  cluster_endpoint_private_access = true
  cluster_endpoint_public_access  = true

  cluster_endpoint_public_access_cidrs = var.cluster_endpoint_public_access_cidrs

  # Control plane logs
  cluster_enabled_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  # VPC configuration
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # Give cluster creator administrator permissions
  enable_cluster_creator_admin_permissions = true

  # Managed worker nodes
  eks_managed_node_groups = {
    learning = {
      name                     = "murali-workers"
      iam_role_use_name_prefix = false
      iam_role_name            = "murali-eks-workers-role"

      instance_types = [var.node_instance_type]

      min_size     = var.node_min_size
      max_size     = var.node_max_size
      desired_size = var.node_desired_size

      subnet_ids = module.vpc.private_subnets

      labels = {
        role        = "worker"
        environment = var.environment
      }
    }
  }

  # EKS addons
  cluster_addons = {
    coredns = {
      most_recent = true
    }

    kube-proxy = {
      most_recent = true
    }

    vpc-cni = {
      most_recent = true
    }

    eks-pod-identity-agent = {
      most_recent = true
    }
  }

  # Resource tags
  tags = {
    Project     = "Murali-EKS-DevOps"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
