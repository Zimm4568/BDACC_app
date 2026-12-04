# BDACC_app

A Streamlit application for exploring Formula 1 history and comparing drivers.

This repository supports:
- Local development with Python
- Azure App Service using the existing Terraform configuration
- AWS App Runner using Amazon ECR and the shared Dockerfile
- Google Cloud Run using the shared Dockerfile

The AWS and GCP deployment files are additive. They do not replace or modify the existing Azure Terraform configuration.

## Repository layout

```text
BDACC_app/
├── data/                       # Required CSV datasets
├── environments/              # Existing Azure Terraform variable files
├── deploy/
│   ├── deploy-aws.ps1          # Builds and pushes the image to Amazon ECR
│   └── deploy-gcp.ps1          # Deploys to Google Cloud Run
├── BDACC_proj_1.py             # Streamlit application
├── requirements.txt            # Python dependencies
├── startup.sh                  # Existing Azure App Service startup command
├── Dockerfile                  # Shared container for AWS and GCP
├── .dockerignore
├── main.tf                     # Existing Azure infrastructure
├── providers.tf                # Existing Azure Terraform provider
├── variables.tf
└── outputs.tf
```

Keep the CSV files in `data/` alongside the application. The Dockerfile copies this directory into the container.

## 1. Run locally

### Requirements

- Python 3.12 or newer
- Git
- PowerShell (commands below use PowerShell)

From the repository root:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

Start the application:

```powershell
.\.venv\Scripts\python.exe -m streamlit run BDACC_proj_1.py
```

Open the local URL printed by Streamlit, normally `http://localhost:8501`.

## 2. Shared Docker image

AWS App Runner and Google Cloud Run use the same Dockerfile. The image:
- Uses Python 3.12
- Installs the packages in `requirements.txt`
- Copies `BDACC_proj_1.py` and `data/`
- Starts Streamlit on the port supplied through the `PORT` environment variable (8080 by default)

Build and test the container locally (Docker Desktop must be running):

```powershell
docker build -t bdacc-app .
docker run --rm -p 8080:8080 -e PORT=8080 bdacc-app
```

Open `http://localhost:8080`.

Do not remove `data/` from the Docker build context. The app requires those CSV files.

---

# Azure deployment (existing Terraform)

The existing root-level Terraform configuration deploys to **Azure**, specifically Azure App Service on Linux. It uses the `azurerm` and `random` Terraform providers. It is not AWS or GCP infrastructure.

### Prerequisites

- An Azure subscription with permission to create resources
- Azure CLI
- Terraform 1.6 or newer
- The Azure variable file(s) already stored in `environments/`

Sign in:

```powershell
az login
az account set --subscription "<AZURE_SUBSCRIPTION_ID>"
```

### Inspect the environment variable files

The Terraform variables require an `environment` (`dev` or `prod`) and an Azure `location`. Check the exact variable-file names in your checkout:

```powershell
Get-ChildItem .\environments
```

Use the matching file in the commands below. Do not assume its filename; use the actual `.tfvars` file present in that folder.

### Initialize Terraform

Run from the repository root:

```powershell
terraform init
```

### Deploy the development environment

Create the workspace if it does not already exist:

```powershell
terraform workspace new dev
```

If Terraform reports that the workspace already exists, select it instead:

```powershell
terraform workspace select dev
```

Apply using the actual development `.tfvars` filename found in `environments/`:

```powershell
terraform apply -var-file="environments/<DEV_VARIABLE_FILE>.tfvars"
```

Replace the placeholder with the exact filename. Review the plan and type `yes` when prompted.

### Deploy production

Create or select the production workspace:

```powershell
terraform workspace new prod
```

If it already exists:

```powershell
terraform workspace select prod
```

Apply using the actual production variable file:

```powershell
terraform apply -var-file="environments/<PROD_VARIABLE_FILE>.tfvars"
```

### Get the Azure application URL

After a successful apply:

```powershell
terraform output -raw web_app_url
```

Other outputs include the resource group, App Service name, storage account, and optional database hostnames.

### Azure configuration notes

- `startup.sh` is the existing startup command and starts Streamlit on port 8000.
- `main.tf` configures the Linux App Service to run `bash startup.sh`.
- The Terraform configuration can optionally create Azure SQL or PostgreSQL resources. Both options are disabled by default unless enabled in the variable file.
- The Azure resources are managed by the root-level Terraform configuration. Do not run the Azure Terraform project to deploy AWS or GCP.

### Destroy an Azure environment

Select the workspace you intend to remove, then run:

```powershell
terraform workspace select dev
terraform destroy -var-file="environments/<DEV_VARIABLE_FILE>.tfvars"
```

Replace the file placeholder with the exact development variable filename. Destruction is permanent; verify the workspace and plan before confirming.

---

# AWS deployment (Amazon ECR + App Runner)

This setup uses:
1. **Amazon ECR** to store the Docker image.
2. **AWS App Runner** to run the Streamlit container and provide an HTTPS endpoint.

The deployment script builds the shared Dockerfile and pushes an image tagged `latest` to ECR. Create the App Runner service once in the AWS Console; subsequent image pushes can trigger deployments if automatic deployments are enabled.

### Prerequisites

- An AWS account
- AWS CLI v2 installed and configured
- Docker Desktop installed and running
- IAM permissions to create/use an ECR repository and an App Runner service

Authenticate to AWS. For access-key configuration:

```powershell
aws configure
```

For AWS IAM Identity Center (SSO):

```powershell
aws sso login
```

Confirm the active account:

```powershell
aws sts get-caller-identity
```

### Build and push the image to ECR

From the repository root:

```powershell
.\deploy\deploy-aws.ps1 -AwsRegion "us-east-1"
```

Change the region if desired. The script creates the ECR repository `bdacc-app` if it does not exist, builds the Docker image, and pushes the `latest` tag.

The resulting image URI has this format:

```text
< AWS_ACCOUNT_ID >.dkr.ecr.< AWS_REGION >.amazonaws.com/bdacc-app:latest
```

Use the exact image URI printed by the script (without the spaces shown in the placeholder format).

### Create the App Runner service (first deployment)

1. Open the [AWS App Runner console](https://console.aws.amazon.com/apprunner/home).
2. Choose **Create service**.
3. For source, choose **Container registry** and **Amazon ECR**.
4. Select the `bdacc-app` repository and the `latest` image tag.
5. For deployment settings, choose **Automatic** if you want App Runner to redeploy when a new image is pushed. Otherwise choose manual.
6. For ECR access, create/select an App Runner ECR access role when prompted. This role allows App Runner to pull the private image.
7. Set the service name to `bdacc-app`.
8. In container configuration, set the port to `8080`.
9. Add the environment variable `PORT` with value `8080`.
10. For health checks, use HTTP and the path `/_stcore/health`.
11. Choose **Public endpoint** / allow incoming traffic, then create the service.

When the service status becomes **Running**, open the service's default domain. App Runner provides the HTTPS URL.

### Update the AWS deployment

After changing the application code, datasets, or dependencies, commit/push to GitHub and run the ECR deployment script again:

```powershell
.\deploy\deploy-aws.ps1 -AwsRegion "us-east-1"
```

If App Runner automatic deployments are enabled, the new `latest` image is deployed automatically. If automatic deployments are disabled, start a deployment from the App Runner console.

### AWS cleanup

Delete the App Runner service in the App Runner console. Then, if no longer needed, delete the `bdacc-app` ECR repository and its images in the ECR console.

---

# Google Cloud deployment (Cloud Run)

This setup uses **Google Cloud Run**. Cloud Build builds the container from the repository's Dockerfile, and Cloud Run hosts it behind an HTTPS URL.

### Prerequisites

- A Google Cloud project with billing enabled
- Google Cloud CLI (`gcloud`) installed
- Permission to enable APIs, build containers, and deploy Cloud Run services

Authenticate:

```powershell
gcloud auth login
```

### Deploy

From the repository root, run:

```powershell
.\deploy\deploy-gcp.ps1 -ProjectId "<YOUR_GCP_PROJECT_ID>"
```

Replace the placeholder with your Google Cloud project ID. The script selects the project, enables the Cloud Run, Cloud Build, and Artifact Registry APIs, and deploys the current source to Cloud Run in `us-central1`.

The deployment uses:
- Service name: `bdacc-app`
- Region: `us-central1`
- Container port: `8080`
- Memory: `1 GiB`
- CPU: `1`
- Maximum instances: `3`
- Public unauthenticated access

Billing must be enabled on the project. The account running the deployment needs permission to build and deploy the service.

### Get the Cloud Run URL

```powershell
gcloud run services describe bdacc-app --region us-central1 --format="value(status.url)"
```

### Update the GCP deployment

After changing the application code, datasets, or dependencies, run the deployment script again:

```powershell
.\deploy\deploy-gcp.ps1 -ProjectId "<YOUR_GCP_PROJECT_ID>"
```

Cloud Build rebuilds the container and Cloud Run deploys a new revision.

### GCP cleanup

Delete the Cloud Run service:

```powershell
gcloud run services delete bdacc-app --region us-central1
```

Confirm the deletion when prompted. You can also review and delete unused container images in Artifact Registry.

---

## Deployment summary

| Platform | Hosting service | Image/build service | Infrastructure configuration |
|---|---|---|---|
| Azure | Azure App Service (Linux) | App Service build/deployment | Existing Terraform (`azurerm`) |
| AWS | AWS App Runner | Amazon ECR + Docker | `deploy/deploy-aws.ps1` + App Runner console |
| GCP | Google Cloud Run | Cloud Build + Artifact Registry | `deploy/deploy-gcp.ps1` |

All three platforms run the same Streamlit application code. Azure continues to use its existing startup script and Terraform configuration; AWS and GCP use the shared Dockerfile.

## Important notes

- Keep `requirements.txt`, `BDACC_proj_1.py`, and the complete `data/` directory in the repository.
- Do not commit cloud credentials, `.env` files, Terraform state files, or private keys.
- AWS and GCP deployments are separate from Azure Terraform. Running `terraform apply` at the repository root only manages the Azure resources defined there.
- Cloud services can incur charges. Review the pricing for the selected region and service before deploying.
