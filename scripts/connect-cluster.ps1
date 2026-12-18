$ErrorActionPreference = "Stop"
$Region = "us-east-1"
$ClusterName = "murali-eks-learning"

aws eks update-kubeconfig --region $Region --name $ClusterName
if ($LASTEXITCODE -ne 0) { throw "Could not update kubeconfig. Check cluster and AWS credentials." }

kubectl get nodes -o wide
