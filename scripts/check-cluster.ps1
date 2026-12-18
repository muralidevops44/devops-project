$ErrorActionPreference = "Stop"
Write-Host "Nodes:"
kubectl get nodes -o wide
Write-Host "`nPods in all namespaces:"
kubectl get pods -A
Write-Host "`nServices in all namespaces:"
kubectl get svc -A
