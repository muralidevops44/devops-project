# Murali EKS DevOps Learning Project (GitHub Actions excluded)

This starter project provisions:
- Terraform remote state in S3 with versioning, encryption, public-access blocking, and native S3 state locking.
- A VPC across `us-east-1a` and `us-east-1b`, with public/private subnets and one NAT Gateway.
- An Amazon EKS cluster with two managed worker nodes in private subnets.
- A sample Nginx container build and Kubernetes Deployment + LoadBalancer Service.
- Optional scripts for checking the cluster and taking a simple Kubernetes manifest backup to S3.

## Important cost and safety notes
This is a learning environment, not a production reference architecture.
- EKS control plane, EC2 worker nodes, NAT Gateway, EBS, load balancers, and data transfer can incur charges.
- A single NAT Gateway reduces cost compared with one per AZ, but creates an AZ-level dependency.
- The EKS public API endpoint is enabled. Restrict its CIDR before applying. Do not leave `0.0.0.0/0` in place.
- The sample uses two `t3.small` nodes. Confirm regional availability, account quotas, and pricing.
- Run `terraform destroy` when finished, but first remove Kubernetes LoadBalancer Services so their AWS load balancers are cleaned up.
- Never commit credentials, Terraform state, `.tfvars` files containing secrets, or Docker Hub tokens.

## Prerequisites
Install:
- Terraform >= 1.10
- AWS CLI v2
- kubectl
- Docker
- PowerShell (Windows) or Bash

Configure AWS credentials using an IAM role or `aws configure`, then verify:
```powershell
aws sts get-caller-identity
aws configure set region us-east-1
terraform version
aws --version
kubectl version --client
docker --version
```

The identity needs permissions to manage S3 backend resources, VPC, IAM, EKS, EC2, security groups, and related resources. Use a least-privilege role in a real environment.

## Folder structure
```text
murali-eks-devops-project/
├── bootstrap/
│   └── create-backend.ps1
├── terraform/
│   ├── versions.tf
│   ├── backend.tf
│   ├── provider.tf
│   ├── variables.tf
│   ├── vpc.tf
│   ├── eks.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
├── app/
│   ├── Dockerfile
│   └── index.html
├── kubernetes/
│   ├── deployment.yaml
│   └── service.yaml
└── scripts/
    ├── connect-cluster.ps1
    ├── check-cluster.ps1
    └── backup-manifests.ps1
```

## Step 1 — Create the remote state bucket
Open PowerShell in the project folder and run:
```powershell
.\bootstrap\create-backend.ps1
```
The script creates a globally unique bucket name using your AWS account ID. It enables versioning, AES256 encryption, and S3 public-access blocking.

If you want a different bucket name, edit `$BucketName` in the script before running it. S3 bucket names are globally unique.

## Step 2 — Configure Terraform variables
Copy the example:
```powershell
Copy-Item .\terraform\terraform.tfvars.example .\terraform\terraform.tfvars
```
Find your public IPv4 address from your network provider or a trusted IP-check service, then edit `cluster_endpoint_public_access_cidrs` in `terraform.tfvars` to your public IP followed by `/32`, for example:
```hcl
cluster_endpoint_public_access_cidrs = ["203.0.113.10/32"]
```
`203.0.113.10` is only an example. Do not use it as your real address.
If you temporarily use `0.0.0.0/0`, anyone can reach the public EKS API endpoint; authentication is still required, but this is not recommended.

Update `state_bucket` in `terraform.tfvars` and `bucket` in `backend.hcl` to the exact bucket name printed by the bootstrap script.

## Step 3 — Initialize and create the VPC + EKS
```powershell
cd .\terraform
terraform init -backend-config=backend.hcl
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```
Review the plan and type `yes` only if it matches what you intend to create.

The EKS cluster and networking can take several minutes to create.

## Step 4 — Connect kubectl
From the project root:
```powershell
.\scripts\connect-cluster.ps1
.\scripts\check-cluster.ps1
```
Or run directly:
```powershell
aws eks update-kubeconfig --region us-east-1 --name murali-eks-learning
kubectl get nodes -o wide
```

## Step 5 — Build and push the sample image to Docker Hub (manual; no GitHub Actions)
1. Create a Docker Hub repository, e.g. `YOUR_DOCKERHUB_USERNAME/murali-nginx`.
2. Edit `app/index.html` if desired.
3. From the project root:
```powershell
docker login
docker build -t YOUR_DOCKERHUB_USERNAME/murali-nginx:1.0 ./app
docker push YOUR_DOCKERHUB_USERNAME/murali-nginx:1.0
```
4. Edit `kubernetes/deployment.yaml` and replace `YOUR_DOCKERHUB_USERNAME` with your Docker Hub username.
5. Deploy:
```powershell
kubectl apply -f .\kubernetes\deployment.yaml
kubectl apply -f .\kubernetes\service.yaml
kubectl get pods
kubectl get svc nginx-service --watch
```
Wait for the Service `EXTERNAL-IP` / hostname to appear, then open it in a browser. A `LoadBalancer` Service provisions an AWS network load balancer through the EKS cloud provider integration.

## Step 6 — Basic monitoring
```powershell
kubectl get nodes
kubectl get pods -A
kubectl get svc -A
kubectl describe pods -l app=nginx
kubectl logs deployment/nginx-deployment
```
EKS control-plane logging is enabled for API, audit, authenticator, controllerManager, and scheduler logs. These logs are sent to CloudWatch and incur charges based on ingestion and retention.

## Step 7 — Optional manifest backup
Create a backup bucket separately, or use an existing private bucket:
```powershell
aws s3 mb s3://YOUR-UNIQUE-BACKUP-BUCKET --region us-east-1
```
Then:
```powershell
.\scripts\backup-manifests.ps1 -BucketName YOUR-UNIQUE-BACKUP-BUCKET
```
This backs up Kubernetes YAML output for the current cluster. It is not a full persistent-volume/database backup.

## Cleanup
Delete the Kubernetes Service first so AWS can remove its load balancer:
```powershell
kubectl delete -f .\kubernetes\service.yaml
kubectl delete -f .\kubernetes\deployment.yaml
```
Then destroy Terraform resources:
```powershell
cd .\terraform
terraform destroy
```
The Terraform state bucket is intentionally separate and is not destroyed by the project. Delete it only after you are certain you no longer need the state or its versions. Do not delete it while Terraform still needs it.

## Troubleshooting
- `NoSuchBucket`: confirm the backend bucket name in `terraform.tfvars` matches the bootstrap output.
- `AccessDenied`: check the AWS identity and IAM permissions with `aws sts get-caller-identity`.
- `Unauthorized` from Kubernetes: run the connect script and ensure your AWS identity is authorized for the EKS cluster.
- Nodes `NotReady` or absent: inspect the EKS node group in AWS and run `kubectl get nodes`.
- LoadBalancer pending: inspect Service events with `kubectl describe svc nginx-service`; verify subnet tags and AWS permissions.
