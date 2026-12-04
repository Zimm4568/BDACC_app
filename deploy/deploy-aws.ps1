param(
    [string]$AwsRegion = "us-east-1",
    [string]$RepositoryName = "bdacc-app"
)

$ErrorActionPreference = "Stop"

# Run this script from the repository root.
$accountId = aws sts get-caller-identity --query Account --output text
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($accountId)) {
    throw "AWS CLI authentication failed. Run 'aws configure' or 'aws sso login' first."
}

$registry = "$accountId.dkr.ecr.$AwsRegion.amazonaws.com"
$image = "${registry}/${RepositoryName}:latest"

aws ecr describe-repositories --repository-names $RepositoryName --region $AwsRegion *> $null
if ($LASTEXITCODE -ne 0) {
    aws ecr create-repository --repository-name $RepositoryName --region $AwsRegion
    if ($LASTEXITCODE -ne 0) { throw "Could not create the ECR repository." }
}

aws ecr get-login-password --region $AwsRegion |
    docker login --username AWS --password-stdin $registry
if ($LASTEXITCODE -ne 0) { throw "Docker could not authenticate to ECR." }

docker build -t "${RepositoryName}:latest" .
if ($LASTEXITCODE -ne 0) { throw "Docker image build failed." }

docker tag "${RepositoryName}:latest" $image
if ($LASTEXITCODE -ne 0) { throw "Docker image tagging failed." }

docker push $image
if ($LASTEXITCODE -ne 0) { throw "Docker image push failed." }

Write-Host ""
Write-Host "Image pushed successfully:"
Write-Host $image
Write-Host ""
Write-Host "Create/update an AWS App Runner service using this ECR image."
