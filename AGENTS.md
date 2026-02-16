# AGENTS.md - AI Coding Agent Guide

This file contains essential information for AI coding agents working on this Terraform AWS GitHub Actions project.

## Project Overview

This is a complete Infrastructure-as-Code (IaC) solution that uses Terraform to provision AWS infrastructure through GitHub Actions workflows. It demonstrates enterprise-grade practices including OIDC authentication, multi-environment deployment with approval gates, and automated rollback capabilities.

**Key Purpose**: Deploy and manage AWS infrastructure (VPC, Subnets, Security Groups, EC2 instances) across multiple environments (dev → qa → stage → prod) with proper governance and security controls.

## Technology Stack

| Component | Version/Type | Purpose |
|-----------|--------------|---------|
| **Terraform** | 1.5.7 | Infrastructure provisioning |
| **AWS Provider** | ~> 5.0 | AWS resource management |
| **GitHub Actions** | Workflows | CI/CD orchestration |
| **Authentication** | OIDC (GitHub → AWS IAM) | Secure, secret-less AWS access |
| **State Backend** | S3 + DynamoDB | Remote state management & locking |
| **OS** | Amazon Linux 2023 | EC2 instance operating system |
| **Web Server** | Apache httpd | Web application server |

## Architecture & Deployment Flow

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   CI Build  │────▶│  DEV Deploy │────▶│  QA Deploy  │────▶│ STAGE Deploy│────▶│ PROD Deploy │
│  (Validate) │     │ (Auto)      │     │ (Plan→App)  │     │ (Plan→App)  │     │ (Plan→App)  │
└─────────────┘     └─────────────┘     └─────────────┘     └─────────────┘     └─────────────┘
                           │                   │                   │                   │
                           ▼                   ▼                   ▼                   ▼
                    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
                    │ No Approval │    │  [APPROVE]  │    │  [APPROVE]  │    │  [APPROVE]  │
                    └─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
```

**Workflow Flow**:
1. **CI Workflow** triggers on code changes → validates and scans security
2. **CD Workflow** triggers on CI success → deploys through environments
3. **DEV**: Auto-deploy (plan + apply, no approval)
4. **QA/STAGE/PROD**: Plan runs first, waits for manual approval via GitHub Environments, then applies

## Project Structure

```
.
├── .github/
│   └── workflows/
│       ├── 01-terraform-ci.yml              # CI: Validate & Security Scan
│       ├── 02-terraform-cd.yml              # CD: Multi-env deployment
│       └── 03-terraform-rollback.yml        # Rollback: Infrastructure destroy
│
├── terraform-manifests/                     # Terraform configuration
│   ├── c1-versions.tf                       # Terraform & provider versions
│   ├── c2-generic-input-variables.tf        # Input variable definitions
│   ├── c3-locals.tf                         # Local values & naming conventions
│   ├── c4-random-resources.tf               # Random string generator
│   ├── c6-01-vpc-input-variables.tf         # VPC variables
│   ├── c6-02-vpc.tf                         # VPC module configuration
│   ├── c6-03-web-security-group.tf          # Web tier security group
│   ├── c6-04-app-security-group.tf          # App tier security group
│   ├── c6-05-db-security-group.tf           # DB tier security group
│   ├── c6-06-bastion-security-group.tf      # Bastion security group
│   ├── c6-07-vpc-outputs.tf                 # VPC outputs
│   ├── c7-01-ec2-input-variables.tf         # EC2 variables
│   ├── c7-02-ami-datasource.tf              # AMI data source (AL2023)
│   ├── c7-03-ec2-instance.tf                # EC2 instance resource
│   ├── c7-04-elastic-ip.tf                  # Elastic IP for instances
│   ├── c7-05-ec2-outputs.tf                 # EC2 outputs
│   ├── terraform.tfvars                     # Global variables
│   ├── dev.tfvars                           # DEV environment values
│   ├── qa.tfvars                            # QA environment values
│   ├── stage.tfvars                         # STAGE environment values
│   ├── prod.tfvars                          # PROD environment values
│   │
│   ├── app-scripts/
│   │   └── web-init.sh                      # EC2 user data script
│   │
│   └── ssh-keys/
│       └── README.md                        # SSH key setup guide
│
├── docs/                                    # Additional documentation
├── README.md                                # Human documentation
└── AGENTS.md                                # This file
```

## File Naming Conventions

Terraform files follow a structured naming pattern:
- **c1-***: Core configuration (versions, providers, backend)
- **c2-***: Generic input variables (business_divsion, environment, aws_region)
- **c3-***: Local values (resource naming prefixes, tags)
- **c4-***: Random resources (unique identifiers)
- **c6-***: Networking (VPC, subnets, security groups)
- **c7-***: Compute (EC2 instances, elastic IPs, AMI data)

Environment-specific values:
- `terraform.tfvars`: Global defaults
- `{env}.tfvars`: Environment overrides (dev, qa, stage, prod)

## Infrastructure Components

### Network Architecture
- **VPC**: Custom address space per environment (10.x.0.0/16)
- **Subnets**:
  - Public Subnets (10.x.1.0/24, 10.x.2.0/24) - Web tier
  - Private Subnets Web (10.x.11.0/24, 10.x.12.0/24) - Web tier backend
  - Private Subnets App (10.x.21.0/24, 10.x.22.0/24) - Application tier
  - Private Subnets DB (10.x.31.0/24, 10.x.32.0/24) - Database tier
- **NAT Gateways**: For private subnet internet access
- **Internet Gateway**: For public subnet internet access
- **Security Groups**: Per-tier traffic filtering

### Compute
- **EC2 Instance**: Amazon Linux 2023
- **Instance Types**:
  - DEV: t3.micro
  - QA: t3.small
  - STAGE: t3.small
  - PROD: t3.medium
- **Authentication**: SSH key-based
- **Elastic IPs**: Static public IPs for web instances
- **User Data**: Apache web server auto-installation

## GitHub Actions Workflows

### CI Workflow (01-terraform-ci.yml)

**Triggers**:
```yaml
push:
  branches: [main, master]
  paths: ['terraform-manifests/**/*.tf', 'terraform-manifests/**/*.tfvars']
pull_request:
  branches: [main, master]
  paths: ['terraform-manifests/**/*.tf', 'terraform-manifests/**/*.tfvars']
```

**Jobs**:
1. `terraform-validate`: Format check, init (no backend), validate
2. `terraform-security-scan`: Checkov security scanning

**Artifacts**: Uploads `terraform-manifests/` for CD workflow

### CD Workflow (02-terraform-cd.yml)

**Trigger**: `workflow_run` completion of CI workflow

**Required Secrets**:
- `AWS_ROLE_ARN`: IAM role ARN for OIDC authentication

**Required Variables** (update in workflow file):
```yaml
S3_BUCKET: "your-terraform-state-bucket"
DYNAMODB_TABLE: "terraform-state-lock"
```

**Jobs**:
1. `deploy-dev`: Auto plan+apply (no approval)
2. `plan-qa`: Plan only → artifact
3. `apply-qa`: Approval-gated apply from artifact
4. `plan-stage`: Plan only → artifact
5. `apply-stage`: Approval-gated apply
6. `plan-prod`: Plan only → artifact
7. `apply-prod`: Approval-gated apply

**GitHub Environments Required**:
- `dev` (no protection)
- `qa-plan` (no protection)
- `qa` (require reviewers)
- `stage-plan` (no protection)
- `stage` (require reviewers)
- `prod-plan` (no protection)
- `prod` (require reviewers)

### Rollback Workflow (03-terraform-rollback.yml)

**Trigger**: Manual only (`workflow_dispatch`)

**Required Inputs**:
- `environment`: Choice (dev/qa/stage/prod)
- `confirm_destroy`: Must type "DESTROY" exactly

**Safety Features**:
- Validation step checks confirmation
- 60-second countdown before destroy
- GitHub Environment approval gates
- Destroy plan review before execution

## Authentication (OIDC)

This project uses GitHub OIDC to authenticate with AWS (no long-lived credentials):

**AWS IAM Setup**:
1. OIDC Provider: `token.actions.githubusercontent.com`
2. IAM Role with trust policy allowing GitHub repo
3. Role ARN stored as GitHub secret: `AWS_ROLE_ARN`

**GitHub Actions Configuration**:
```yaml
- name: Configure AWS Credentials
  uses: aws-actions/configure-aws-credentials@v4
  with:
    role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
    aws-region: ${{ env.AWS_REGION }}
```

**Backend Config** (for Terraform state):
```bash
terraform init \
  -backend-config="bucket=$S3_BUCKET" \
  -backend-config="key=$ENV/terraform.tfstate" \
  -backend-config="region=$AWS_REGION" \
  -backend-config="dynamodb_table=$DYNAMODB_TABLE"
```

## State Management

- **Backend**: S3 bucket with DynamoDB table for locking
- **State Files**: Separate per environment
  - `dev/terraform.tfstate`
  - `qa/terraform.tfstate`
  - `stage/terraform.tfstate`
  - `prod/terraform.tfstate`
- **Encryption**: S3 bucket encryption enabled
- **Versioning**: S3 bucket versioning enabled
- **Locking**: DynamoDB prevents concurrent modifications

## Environment-Specific Configuration

### Network Addressing

| Environment | VPC CIDR | Public Subnets | Private Web | Private App | Private DB |
|-------------|----------|----------------|-------------|-------------|------------|
| dev | 10.1.0.0/16 | 10.1.1.0/24, 10.1.2.0/24 | 10.1.11.0/24, 10.1.12.0/24 | 10.1.21.0/24, 10.1.22.0/24 | 10.1.31.0/24, 10.1.32.0/24 |
| qa | 10.2.0.0/16 | 10.2.1.0/24, 10.2.2.0/24 | 10.2.11.0/24, 10.2.12.0/24 | 10.2.21.0/24, 10.2.22.0/24 | 10.2.31.0/24, 10.2.32.0/24 |
| stage | 10.3.0.0/16 | 10.3.1.0/24, 10.3.2.0/24 | 10.3.11.0/24, 10.3.12.0/24 | 10.3.21.0/24, 10.3.22.0/24 | 10.3.31.0/24, 10.3.32.0/24 |
| prod | 10.4.0.0/16 | 10.4.1.0/24, 10.4.2.0/24 | 10.4.11.0/24, 10.4.12.0/24 | 10.4.21.0/24, 10.4.22.0/24 | 10.4.31.0/24, 10.4.32.0/24 |

### Resource Naming Convention

Resources are named using the pattern:
```
{business_divsion}-{environment}-{resource_type}
```

Example: `tcl-dev-web-1` (EC2 Instance)

## Azure to AWS Mapping

This project is an AWS equivalent of an Azure DevOps + Terraform project. Here are the key mappings:

| Azure Concept | AWS Equivalent | Notes |
|---------------|----------------|-------|
| Azure Virtual Network | AWS VPC | Virtual network isolation |
| Azure Subnet | AWS Subnet | Network segmentation |
| Network Security Group (NSG) | Security Group | Firewall rules |
| Azure VM | EC2 Instance | Virtual machine |
| Azure Public IP | Elastic IP (EIP) | Static public IP |
| Azure Storage Account (state) | S3 + DynamoDB | State storage & locking |
| Azure DevOps Pipelines | GitHub Actions | CI/CD workflows |
| Service Connection (OIDC) | IAM Role (OIDC) | Federated auth |
| Azure location | AWS region | Geographic location |
| Availability Zones | Availability Zones | Same concept |

## Common Modifications

### Adding a New Resource

1. Create new `.tf` file in `terraform-manifests/` following naming convention
2. Define variables in appropriate `c*-input-variables.tf` file
3. Add environment-specific values to `{env}.tfvars` files
4. Test locally: `terraform plan -var-file=dev.tfvars`
5. Commit and push to trigger CI/CD

### Adding a New Environment

1. Create `{newenv}.tfvars` in `terraform-manifests/`
2. Add workflow jobs in `.github/workflows/02-terraform-cd.yml`:
   - `plan-{newenv}` job
   - `apply-{newenv}` job
3. Create GitHub Environments:
   - `{newenv}-plan` (no protection)
   - `{newenv}` (with approvers)
4. Add environment option in `.github/workflows/03-terraform-rollback.yml`
5. Create destroy environment: `{newenv}-destroy`

### Updating Terraform Version

1. Update `TF_VERSION` in workflow files (01, 02, 03)
2. Update `required_version` in `c1-versions.tf`
3. Run `terraform init -upgrade` locally to update lock file
4. Commit `.terraform.lock.hcl` changes

## Security Considerations

1. **No Secrets in Code**: OIDC eliminates need for AWS credentials in GitHub
2. **SSH Keys**: Should be generated per user/environment, not committed
3. **Security Groups**: Restrictive rules, principle of least privilege
4. **Approval Gates**: Production deployments require manual approval
5. **Separate Workflows**: CI, CD, and Rollback are isolated
6. **60-Second Countdown**: Rollback workflow has mandatory delay
7. **State Encryption**: S3 bucket encryption at rest
8. **State Locking**: DynamoDB prevents race conditions
9. **Security Scanning**: Checkov scans for misconfigurations in CI

## Troubleshooting

### Workflow Issues

| Error | Solution |
|-------|----------|
| "Error assuming role" | Verify OIDC provider exists, IAM role trust policy correct, AWS_ROLE_ARN secret set |
| "Backend initialization failed" | Update S3_BUCKET and DYNAMODB_TABLE variables in workflow files |
| "Artifact not found" | Check that previous workflow/job completed successfully |

### Terraform Issues

| Error | Solution |
|-------|----------|
| State lock errors | Check DynamoDB for stuck locks, manually unlock if needed |
| Provider version conflicts | Delete `.terraform/` directory and re-init |
| EC2 key pair not found | Import SSH public key to AWS EC2 in correct region |

## Testing Locally

```bash
cd terraform-manifests

# Initialize with dev backend
terraform init \
  -backend-config="bucket=your-terraform-state-bucket" \
  -backend-config="key=dev/terraform.tfstate" \
  -backend-config="region=us-west-2" \
  -backend-config="dynamodb_table=terraform-state-lock"

# Plan changes
terraform plan -var-file=dev.tfvars

# Apply changes
terraform apply -var-file=dev.tfvars

# Destroy resources
terraform destroy -var-file=dev.tfvars
```

## Important Notes for Agents

1. **Never commit secrets**: AWS credentials, SSH private keys
2. **State is critical**: Never delete state files from S3
3. **Approval gates**: QA/STAGE/PROD require GitHub Environment approvals
4. **Rollback is destructive**: The rollback workflow permanently destroys infrastructure
5. **OIDC requires setup**: GitHub OIDC provider and IAM role must be configured first
6. **Regional resources**: EC2 key pairs must be imported to the correct region
7. **VPC Module**: Uses community terraform-aws-modules/vpc/aws module (~> 5.0)
8. **Workflow artifacts**: Plans are saved as artifacts for audit and apply stages
