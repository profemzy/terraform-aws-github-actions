# Azure to AWS Infrastructure Comparison

This document provides a detailed comparison between the Azure DevOps + Terraform project and this AWS + GitHub Actions equivalent.

## Overview

Both projects accomplish the same goal: deploying multi-tier infrastructure across multiple environments with CI/CD automation, approvals, and security best practices. The key differences lie in the cloud provider and the CI/CD platform.

## Infrastructure Components Comparison

### Networking

| Azure | AWS | Notes |
|-------|-----|-------|
| **Virtual Network (VNet)** | **VPC** | Both provide network isolation |
| Address Space: 10.x.0.0/16 | CIDR Block: 10.x.0.0/16 | Same IP addressing scheme |
| **Subnets** | **Subnets** | Same concept, different implementation |
| Web Subnet: 10.x.1.0/24 | Public Subnets: 10.x.1.0/24, 10.x.2.0/24 | AWS uses 2 AZs |
| App Subnet: 10.x.11.0/24 | Private Subnets Web: 10.x.11.0/24, 10.x.12.0/24 | AWS more granular |
| DB Subnet: 10.x.21.0/24 | Private Subnets App: 10.x.21.0/24, 10.x.22.0/24 | Multi-AZ by default |
| Bastion Subnet: 10.x.100.0/24 | Private Subnets DB: 10.x.31.0/24, 10.x.32.0/24 | AWS separates DB tier |
| **Network Security Group (NSG)** | **Security Group** | Similar firewall functionality |
| NSG applied to subnets | SG applied to instances/ENIs | Different attachment model |
| Inbound/Outbound security rules | Ingress/Egress rules | Same concepts, different names |
| **No direct equivalent** | **Internet Gateway** | AWS explicit IGW for internet access |
| **No direct equivalent** | **NAT Gateway** | AWS explicit NAT for private subnets |

### Compute

| Azure | AWS | Notes |
|-------|-----|-------|
| **Azure Virtual Machine** | **EC2 Instance** | Virtual machine instances |
| RHEL 10-lvm-gen2 | Amazon Linux 2023 | Different OS choice |
| Standard_DS1_v2 | t3.micro (dev) | Similar performance tier |
| **Azure Public IP** | **Elastic IP (EIP)** | Static public IP addresses |
| Dynamic or Static | Always static when associated | AWS EIPs are always static |
| **Network Interface** | **ENI (Elastic Network Interface)** | Same concept |
| **Custom Script Extension** | **User Data** | Instance initialization |

### Identity & Authentication

| Azure | AWS | Notes |
|-------|-----|-------|
| **Service Principal** | **IAM Role** | Service identity |
| **Azure AD** | **IAM** | Identity management |
| **Service Connection (OIDC)** | **OIDC Provider + IAM Role** | Federated identity |
| Azure DevOps Service Connection | GitHub OIDC → AWS STS | Temporary credentials |
| ARM_USE_OIDC=true | role-to-assume parameter | Configuration method |
| ARM_CLIENT_ID, ARM_TENANT_ID | AWS STS assumes role | Auth mechanism |

### State Management

| Azure | AWS | Notes |
|-------|-----|-------|
| **Azure Storage Account** | **S3 Bucket** | Backend storage |
| Container: tfstatefiles | Bucket: terraform-state-bucket | Object storage |
| Blob lease for locking | **DynamoDB Table** for locking | AWS requires separate service |
| Account-level encryption | Bucket encryption (AES256/KMS) | Both support encryption |
| Versioning supported | Versioning supported | Same capability |

## CI/CD Platform Comparison

### Pipeline/Workflow Structure

| Azure DevOps | GitHub Actions | Notes |
|--------------|----------------|-------|
| **Pipelines (YAML)** | **Workflows (YAML)** | Similar YAML-based |
| `azure-pipelines.yml` | `.github/workflows/*.yml` | File location differs |
| **Stages** | **Jobs** | Grouping unit |
| **Jobs** | **Steps** | Execution unit |
| **Tasks** | **Actions** | Reusable components |
| `trigger:` | `on:` | Trigger definition |
| `pool: ubuntu-24.04` | `runs-on: ubuntu-latest` | Runner specification |

### Trigger Mechanisms

| Azure DevOps | GitHub Actions | Notes |
|--------------|----------------|-------|
| **Branch trigger** | **push:** | Code push events |
| **Path filters** | **paths:** | File-based triggers |
| **PR trigger** | **pull_request:** | PR events |
| **Pipeline trigger** | **workflow_run:** | Pipeline chaining |
| **Manual (none)** | **workflow_dispatch:** | Manual triggers |

### Authentication Tasks

| Azure DevOps | GitHub Actions | Notes |
|--------------|----------------|-------|
| `AzureCLI@2` task | `aws-actions/configure-aws-credentials@v4` | Cloud auth |
| Service Connection | OIDC + IAM Role | Auth method |
| Environment variables auto-set | Must configure manually | Setup difference |
| ARM_CLIENT_ID from connection | From STS assume role | Credential source |

### Environment & Approvals

| Azure DevOps | GitHub Actions | Notes |
|--------------|----------------|-------|
| **Environments** | **Environments** | Same concept |
| Approvals and checks | Protection rules | Same functionality |
| Manual validation task | Required reviewers | Approval mechanism |
| Environment variables | Environment secrets | Secret storage |
| Can have multiple approvers | Can have multiple reviewers | Same capability |

### Artifacts

| Azure DevOps | GitHub Actions | Notes |
|--------------|----------------|-------|
| `PublishBuildArtifacts@1` | `actions/upload-artifact@v4` | Upload artifacts |
| `DownloadBuildArtifacts@1` | `actions/download-artifact@v4` | Download artifacts |
| Retention: 30 days default | Retention: 90 days default | Different defaults |
| Pipeline artifacts | Workflow artifacts | Same concept |

## Workflow Comparison

### CI Pipeline (Build/Validate)

#### Azure DevOps Pipeline
```yaml
trigger:
  branches:
    include: [master, main]
  paths:
    include: ['*.tf', '*.tfvars']

pool:
  vmImage: ubuntu-24.04

steps:
  - task: TerraformInstaller@0
  - task: TerraformTaskV4@4
    inputs:
      command: 'init'
      backendServiceArm: 'serviceConnection'
  - task: TerraformTaskV4@4
    inputs:
      command: 'validate'
  - task: PublishBuildArtifacts@1
```

#### GitHub Actions Workflow
```yaml
on:
  push:
    branches: [main, master]
    paths: ['terraform-manifests/**/*.tf']

jobs:
  terraform-validate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: hashicorp/setup-terraform@v3
      - run: terraform init -backend=false
      - run: terraform validate
      - uses: actions/upload-artifact@v4
```

### CD Pipeline (Deploy)

#### Azure DevOps - DEV Stage
```yaml
stages:
  - stage: Dev_Deploy
    jobs:
      - deployment: Deploy
        environment: dev
        pool:
          vmImage: ubuntu-24.04
        strategy:
          runOnce:
            deploy:
              steps:
                - task: AzureCLI@2
                  inputs:
                    azureSubscription: 'serviceConnection'
                    scriptType: 'bash'
                    scriptLocation: 'inlineScript'
                    inlineScript: |
                      terraform init
                      terraform plan -var-file=dev.tfvars
                      terraform apply -auto-approve
```

#### GitHub Actions - DEV Job
```yaml
jobs:
  deploy-dev:
    runs-on: ubuntu-latest
    environment: dev
    steps:
      - uses: actions/checkout@v4
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
      - uses: hashicorp/setup-terraform@v3
      - run: terraform init -backend-config="bucket=$S3_BUCKET"
      - run: terraform plan -var-file=dev.tfvars
      - run: terraform apply -auto-approve
```

### Plan → Approval → Apply Flow

#### Azure DevOps
- **Separate stages**: `QA_Plan` and `QA_Apply`
- **Dependency**: `QA_Apply` depends on `QA_Plan`
- **Approval**: Environment approval on `QA_Apply` stage
- **Plan storage**: Published as pipeline artifact

#### GitHub Actions
- **Separate jobs**: `plan-qa` and `apply-qa`
- **Dependency**: `apply-qa` needs `plan-qa`
- **Approval**: Environment protection rule on `apply-qa` job
- **Plan storage**: Uploaded as workflow artifact

## Environment Configuration

### DEV Environment

| Azure | AWS | Notes |
|-------|-----|-------|
| Location: westus | Region: us-west-2 | Similar west coast locations |
| VNet: 10.1.0.0/16 | VPC: 10.1.0.0/16 | Same CIDR |
| VM Size: Standard_DS1_v2 | Instance Type: t3.micro | Similar specs |
| Auto-deploy: Yes | Auto-deploy: Yes | Same behavior |

### PROD Environment

| Azure | AWS | Notes |
|-------|-----|-------|
| Location: westus | Region: us-west-2 | Same region |
| VNet: 10.4.0.0/16 | VPC: 10.4.0.0/16 | Same CIDR |
| VM Size: Larger | Instance Type: t3.medium | Scaled up |
| Approval: Required | Approval: Required | Same governance |

## Terraform Provider Comparison

### Azure Provider Configuration
```hcl
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.58"
    }
  }
  backend "azurerm" {
    # Configuration via backend-config
  }
}

provider "azurerm" {
  features {}
  use_oidc = true
}
```

### AWS Provider Configuration
```hcl
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  backend "s3" {
    # Configuration via backend-config
  }
}

provider "aws" {
  region = var.aws_region
  default_tags {
    tags = {
      Environment = var.environment
    }
  }
}
```

## Key Differences Summary

### Advantages of Azure DevOps Approach
1. ✅ **Integrated platform**: Repos, Pipelines, Boards in one place
2. ✅ **Native Azure integration**: Easier Azure resource management
3. ✅ **Enterprise features**: Advanced security, audit logs
4. ✅ **Service Connections**: Simplified authentication setup

### Advantages of GitHub Actions Approach
1. ✅ **Open source friendly**: Public repos get free unlimited minutes
2. ✅ **Larger marketplace**: More community actions available
3. ✅ **Better Git integration**: Native GitHub PR experience
4. ✅ **Matrix builds**: Built-in parallel execution
5. ✅ **Simpler YAML**: Less verbose syntax

### Advantages of AWS Infrastructure
1. ✅ **Mature services**: Longer-established cloud platform
2. ✅ **Global reach**: More regions and availability zones
3. ✅ **Rich ecosystem**: Extensive third-party integrations
4. ✅ **VPC module**: Community terraform-aws-modules/vpc

### Advantages of Azure Infrastructure
1. ✅ **Hybrid cloud**: Better integration with on-premises
2. ✅ **Microsoft stack**: Seamless Windows/SQL integration
3. ✅ **Pricing**: Sometimes more cost-effective
4. ✅ **NSG simplicity**: Subnet-level security groups

## Cost Comparison (Approximate Monthly)

### DEV Environment

| Component | Azure | AWS |
|-----------|-------|-----|
| Compute (1x small VM) | ~$30 | ~$7 (t3.micro) |
| VNet/VPC | Free | Free |
| Public IP | ~$3 | ~$3.60 |
| NAT Gateway | ~$30 | ~$32 |
| State Storage | ~$1 | ~$1 (S3 + DynamoDB) |
| **Total** | **~$64/mo** | **~$44/mo** |

### PROD Environment

| Component | Azure | AWS |
|-----------|-------|-----|
| Compute (2x medium VMs) | ~$140 | ~$60 (2x t3.medium) |
| VNet/VPC | Free | Free |
| Public IPs | ~$6 | ~$7.20 |
| NAT Gateways | ~$60 (2 AZs) | ~$64 (2 AZs) |
| State Storage | ~$2 | ~$2 |
| **Total** | **~$208/mo** | **~$133/mo** |

*Note: Prices are approximate and vary by region and commitment level*

## Migration Path

### Azure → AWS Migration Steps

1. **State Backend Setup**:
   - Azure: Create Storage Account + Container
   - AWS: Create S3 Bucket + DynamoDB Table

2. **Authentication**:
   - Azure: Create Service Principal + Service Connection
   - AWS: Create OIDC Provider + IAM Role + GitHub Secret

3. **Infrastructure Code**:
   - Replace `azurerm` provider with `aws` provider
   - Map Azure resources to AWS equivalents (VNet → VPC, NSG → SG, etc.)
   - Update resource naming conventions

4. **CI/CD**:
   - Convert Azure Pipelines YAML to GitHub Actions YAML
   - Replace `AzureCLI` task with `configure-aws-credentials` action
   - Update environment configurations

5. **Testing**:
   - Test in DEV environment first
   - Validate all workflows (CI, CD, Rollback)
   - Verify approvals and environment protections

## Conclusion

Both approaches achieve the same goal with similar patterns:
- Multi-environment deployment
- Infrastructure as Code
- Approval gates for production
- OIDC authentication (no secrets)
- Remote state management
- Automated rollback capabilities

The choice between them depends on:
- **Existing ecosystem**: Already using Azure/AWS?
- **Team expertise**: More familiar with which platform?
- **Cost considerations**: Budget constraints?
- **Compliance requirements**: Specific cloud requirements?
- **Git platform preference**: Azure Repos vs GitHub?

Both are enterprise-ready solutions with proven scalability and security.
