param(
    [Parameter(Mandatory = $true)]
    [string]$BucketName
)

$ErrorActionPreference = "Stop"
$Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$BackupDir = Join-Path $env:TEMP "eks-manifest-backup-$Timestamp"
New-Item -ItemType Directory -Path $BackupDir | Out-Null

kubectl get deployments,services,configmaps,ingresses -A -o yaml |
    Out-File -Encoding utf8 (Join-Path $BackupDir "cluster-resources.yaml")

if ($LASTEXITCODE -ne 0) { throw "kubectl export failed." }

$Archive = "$BackupDir.zip"
Compress-Archive -Path "$BackupDir\*" -DestinationPath $Archive

aws s3 cp $Archive "s3://$BucketName/eks-manifest-backups/$Timestamp.zip" --region us-east-1
if ($LASTEXITCODE -ne 0) { throw "S3 backup upload failed." }

Write-Host "Backup uploaded: s3://$BucketName/eks-manifest-backups/$Timestamp.zip" -ForegroundColor Green
