param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectId,

    [string]$Region = "us-central1",
    [string]$ServiceName = "bdacc-app"
)

$ErrorActionPreference = "Stop"

# Run this script from the repository root.
gcloud config set project $ProjectId
if ($LASTEXITCODE -ne 0) { throw "Could not select the Google Cloud project." }

gcloud services enable run.googleapis.com cloudbuild.googleapis.com artifactregistry.googleapis.com
if ($LASTEXITCODE -ne 0) { throw "Could not enable the required Google Cloud APIs." }

gcloud run deploy $ServiceName `
    --source . `
    --region $Region `
    --allow-unauthenticated `
    --port 8080 `
    --memory 1Gi `
    --cpu 1 `
    --max-instances 3 `
    --timeout 300

if ($LASTEXITCODE -ne 0) { throw "Cloud Run deployment failed." }
