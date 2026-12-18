$ErrorActionPreference = "Stop"
$Region = "us-east-1"
$AccountId = aws sts get-caller-identity --query Account --output text
if ($LASTEXITCODE -ne 0 -or -not $AccountId) {
    throw "Could not identify AWS account. Configure AWS CLI credentials first."
}

$BucketName = "murali-eks-tfstate-$AccountId"
Write-Host "Creating Terraform state bucket: $BucketName"

$Existing = aws s3api head-bucket --bucket $BucketName 2>$null
if ($LASTEXITCODE -eq 0) {
    Write-Host "Bucket already exists and is accessible: $BucketName"
} else {
    aws s3api create-bucket --bucket $BucketName --region $Region
    if ($LASTEXITCODE -ne 0) { throw "Bucket creation failed. The name may be taken or permissions may be missing." }
}

aws s3api put-bucket-versioning --bucket $BucketName --versioning-configuration Status=Enabled --region $Region
if ($LASTEXITCODE -ne 0) { throw "Could not enable bucket versioning." }

$Encryption = '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-bucket-encryption --bucket $BucketName --server-side-encryption-configuration $Encryption --region $Region
if ($LASTEXITCODE -ne 0) { throw "Could not enable default bucket encryption." }

aws s3api put-public-access-block --bucket $BucketName --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true --region $Region
if ($LASTEXITCODE -ne 0) { throw "Could not block public access." }

Write-Host ""
Write-Host "Backend bucket ready: $BucketName" -ForegroundColor Green
Write-Host "Copy this value into terraform/terraform.tfvars as state_bucket."
