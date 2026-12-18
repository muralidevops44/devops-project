variable "aws_region" {
  description = "AWS region for this learning project."
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  type    = string
  default = "learning"
}

variable "cluster_name" {
  type    = string
  default = "murali-eks-learning"
}

variable "state_bucket" {
  description = "Existing S3 bucket created by bootstrap/create-backend.ps1."
  type        = string
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "Your public IPv4 CIDR(s), ideally your-public-ip/32. Restrict this before apply."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version. Confirm it is supported in us-east-1 when applying."
  type        = string
  default     = "1.32"
}

variable "node_instance_type" {
  type    = string
  default = "t3.small"
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 2
}
