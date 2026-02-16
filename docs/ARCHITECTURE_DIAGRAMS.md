# Infrastructure Architecture Diagrams
## Detailed Visual Reference for Azure → AWS Migration

---

## 1. Current State: Azure Architecture (Detailed)

```
┌───────────────────────────────────────────────────────────────────────────────┐
│                           AZURE DEVOPS ORGANIZATION                           │
│                                                                               │
│  ┌─────────────────────────────────────────────────────────────────────────┐ │
│  │                          AZURE REPOS (Git)                              │ │
│  │  Branch: main                                                           │ │
│  │  Files: *.tf, *.tfvars, azure-pipelines.yml                             │ │
│  └─────────────────────────────────────────────────────────────────────────┘ │
│                                    ↓                                          │
│  ┌─────────────────────────────────────────────────────────────────────────┐ │
│  │                          AZURE PIPELINES                                │ │
│  │                                                                         │ │
│  │  ┌────────────┐    ┌────────────┐    ┌────────────┐    ┌────────────┐ │ │
│  │  │ CI Stage   │ →  │ Dev Stage  │ →  │ QA Stage   │ →  │ Prod Stage │ │ │
│  │  │ (Validate) │    │ (Auto)     │    │ (Approval) │    │ (Approval) │ │ │
│  │  └────────────┘    └────────────┘    └────────────┘    └────────────┘ │ │
│  │                                                                         │ │
│  │  Service Connection (OIDC):                                            │ │
│  │  ├─ ARM_CLIENT_ID: abc-123-def                                         │ │
│  │  ├─ ARM_TENANT_ID: xyz-789-uvw                                         │ │
│  │  └─ ARM_SUBSCRIPTION_ID: sub-456-ghi                                   │ │
│  └─────────────────────────────────────────────────────────────────────────┘ │
└───────────────────────────────────────────────────────────────────────────────┘
                                      ↓
                         Azure AD Authentication (OIDC)
                                      ↓
┌───────────────────────────────────────────────────────────────────────────────┐
│                              AZURE SUBSCRIPTION                               │
│                            (West US Region)                                   │
│                                                                               │
│  ┌─────────────────────────────────────────────────────────────────────────┐ │
│  │                    RESOURCE GROUP: rg-dev-001                           │ │
│  │                                                                         │ │
│  │  ┌───────────────────────────────────────────────────────────────────┐ │ │
│  │  │              VIRTUAL NETWORK: vnet-dev                            │ │ │
│  │  │              Address Space: 10.1.0.0/16                           │ │ │
│  │  │                                                                   │ │ │
│  │  │  ┌─────────────────────────────────────────────────────────────┐ │ │ │
│  │  │  │ Subnet: web-subnet (10.1.1.0/24)                            │ │ │ │
│  │  │  │                                                             │ │ │ │
│  │  │  │  ┌──────────────────────────────────────────────────────┐  │ │ │ │
│  │  │  │  │ Virtual Machine: vm-web-dev-01                       │  │ │ │ │
│  │  │  │  │                                                      │  │ │ │ │
│  │  │  │  │ - OS: RHEL 10-lvm-gen2                               │  │ │ │ │
│  │  │  │  │ - Size: Standard_DS1_v2 (1 vCPU, 3.5GB RAM)          │  │ │ │ │
│  │  │  │  │ - OS Disk: 30GB Premium SSD                          │  │ │ │ │
│  │  │  │  │ - Custom Script Extension: web-init.sh               │  │ │ │ │
│  │  │  │  │                                                      │  │ │ │ │
│  │  │  │  │ Network Interface:                                   │  │ │ │ │
│  │  │  │  │  ├─ Private IP: 10.1.1.4                             │  │ │ │ │
│  │  │  │  │  ├─ Public IP: 20.x.x.x (Dynamic)                    │  │ │ │ │
│  │  │  │  │  └─ NSG: nsg-web                                     │  │ │ │ │
│  │  │  │  └──────────────────────────────────────────────────────┘  │ │ │ │
│  │  │  └─────────────────────────────────────────────────────────────┘ │ │ │
│  │  │                                                                   │ │ │
│  │  │  ┌─────────────────────────────────────────────────────────────┐ │ │ │
│  │  │  │ Subnet: app-subnet (10.1.11.0/24)                           │ │ │ │
│  │  │  │ (Future: Application Tier)                                  │ │ │ │
│  │  │  └─────────────────────────────────────────────────────────────┘ │ │ │
│  │  │                                                                   │ │ │
│  │  │  ┌─────────────────────────────────────────────────────────────┐ │ │ │
│  │  │  │ Subnet: db-subnet (10.1.21.0/24)                            │ │ │ │
│  │  │  │ (Future: Database Tier)                                     │ │ │ │
│  │  │  └─────────────────────────────────────────────────────────────┘ │ │ │
│  │  │                                                                   │ │ │
│  │  │  Network Security Groups:                                         │ │ │
│  │  │  ┌─────────────────────────────────────────────────────────────┐ │ │ │
│  │  │  │ nsg-web (Attached to web-subnet)                            │ │ │ │
│  │  │  │  Priority │ Name      │ Port  │ Protocol │ Source          │ │ │ │
│  │  │  │  ──────────────────────────────────────────────────────────│ │ │ │
│  │  │  │  100      │ AllowHTTP │ 80    │ TCP      │ Internet        │ │ │ │
│  │  │  │  110      │ AllowHTTP │ 443   │ TCP      │ Internet        │ │ │ │
│  │  │  │  120      │ AllowSSH  │ 22    │ TCP      │ Admin IP        │ │ │ │
│  │  │  │  65000    │ DenyAll   │ *     │ *        │ *               │ │ │ │
│  │  │  └─────────────────────────────────────────────────────────────┘ │ │ │
│  │  └───────────────────────────────────────────────────────────────────┘ │ │
│  │                                                                         │ │
│  │  ┌───────────────────────────────────────────────────────────────────┐ │ │
│  │  │              STORAGE ACCOUNT: sttfstate001                        │ │ │
│  │  │                                                                   │ │ │
│  │  │  Container: tfstatefiles                                         │ │ │
│  │  │  ├─ dev.terraform.tfstate (v1, v2, v3...)                        │ │ │
│  │  │  ├─ qa.terraform.tfstate                                         │ │ │
│  │  │  ├─ stage.terraform.tfstate                                      │ │ │
│  │  │  └─ prod.terraform.tfstate                                       │ │ │
│  │  │                                                                   │ │ │
│  │  │  Features:                                                        │ │ │
│  │  │  ✓ Versioning enabled (immutable)                                │ │ │
│  │  │  ✓ Soft delete (30 days)                                         │ │ │
│  │  │  ✓ Encryption at rest (Microsoft-managed keys)                   │ │ │
│  │  │  ✓ Blob lease for state locking                                  │ │ │
│  │  │  ✓ Private endpoint                                              │ │ │
│  │  └───────────────────────────────────────────────────────────────────┘ │ │
│  └─────────────────────────────────────────────────────────────────────────┘ │
│                                                                               │
│  Resource Tags (All Resources):                                              │
│  ├─ Environment: dev                                                         │
│  ├─ ManagedBy: Terraform                                                     │
│  ├─ Project: azure-terraform-devops                                          │
│  └─ CostCenter: Engineering                                                  │
└───────────────────────────────────────────────────────────────────────────────┘

Cost Breakdown (DEV):
- VM Standard_DS1_v2:      $30.00/mo
- OS Disk Premium SSD:     $4.00/mo
- Public IP:               $3.00/mo
- Storage Account:         $1.00/mo
- Azure DevOps Pipelines:  $8.00/mo (400 minutes)
Total:                     $46.00/mo
```

---

## 2. Target State: AWS Architecture (Detailed)

```
┌───────────────────────────────────────────────────────────────────────────────┐
│                           GITHUB REPOSITORY                                   │
│                       github.com/profemzy/terraform-aws-*                     │
│                                                                               │
│  ┌─────────────────────────────────────────────────────────────────────────┐ │
│  │                        REPOSITORY STRUCTURE                             │ │
│  │  Branch: main                                                           │ │
│  │  ├─ terraform-manifests/                                                │ │
│  │  │  ├─ *.tf (Infrastructure code)                                       │ │
│  │  │  ├─ *.tfvars (Environment configs)                                   │ │
│  │  │  └─ app-scripts/web-init.sh                                          │ │
│  │  └─ .github/workflows/                                                  │ │
│  │     ├─ 01-terraform-ci.yml                                              │ │
│  │     ├─ 02-terraform-cd.yml                                              │ │
│  │     └─ 03-terraform-rollback.yml                                        │ │
│  └─────────────────────────────────────────────────────────────────────────┘ │
│                                    ↓                                          │
│  ┌─────────────────────────────────────────────────────────────────────────┐ │
│  │                          GITHUB ACTIONS                                 │ │
│  │                                                                         │ │
│  │  Workflow 1: CI (Validation)                                           │ │
│  │  ┌────────────────────────────────────────────────────────────────┐    │ │
│  │  │ Job: terraform-validate                                        │    │ │
│  │  │  └─ terraform fmt -check                                       │    │ │
│  │  │  └─ terraform init -backend=false                              │    │ │
│  │  │  └─ terraform validate                                         │    │ │
│  │  │  └─ checkov -d terraform-manifests                             │    │ │
│  │  └────────────────────────────────────────────────────────────────┘    │ │
│  │                                                                         │ │
│  │  Workflow 2: CD (Deployment)                                           │ │
│  │  ┌────────────────────────────────────────────────────────────────┐    │ │
│  │  │ Job: plan-dev                                                  │    │ │
│  │  │  Environment: dev-plan                                         │    │ │
│  │  │  └─ aws-actions/configure-aws-credentials@v4                   │    │ │
│  │  │     (OIDC with role-to-assume)                                 │    │ │
│  │  │  └─ terraform init -backend-config="..."                       │    │ │
│  │  │  └─ terraform plan -var-file=dev.tfvars -out=tfplan           │    │ │
│  │  │  └─ actions/upload-artifact@v4                                 │    │ │
│  │  └────────────────────────────────────────────────────────────────┘    │ │
│  │  ┌────────────────────────────────────────────────────────────────┐    │ │
│  │  │ Job: apply-dev                                                 │    │ │
│  │  │  Environment: dev (no approval)                                │    │ │
│  │  │  Needs: plan-dev                                               │    │ │
│  │  │  └─ actions/download-artifact@v4                               │    │ │
│  │  │  └─ terraform apply tfplan                                     │    │ │
│  │  └────────────────────────────────────────────────────────────────┘    │ │
│  │  [... similar for QA, STAGE, PROD with approvals ...]                  │ │
│  │                                                                         │ │
│  │  Workflow 3: Rollback (Manual)                                         │ │
│  │  ┌────────────────────────────────────────────────────────────────┐    │ │
│  │  │ Trigger: workflow_dispatch                                     │    │ │
│  │  │ Inputs:                                                        │    │ │
│  │  │  - environment: [dev/qa/stage/prod]                            │    │ │
│  │  │  - confirm_destroy: "DESTROY"                                  │    │ │
│  │  │ Steps:                                                         │    │ │
│  │  │  └─ Approval gate (for qa/stage/prod)                          │    │ │
│  │  │  └─ 60-second countdown                                        │    │ │
│  │  │  └─ terraform destroy -auto-approve                            │    │ │
│  │  └────────────────────────────────────────────────────────────────┘    │ │
│  └─────────────────────────────────────────────────────────────────────────┘ │
│                                                                               │
│  GitHub Secrets:                                                             │
│  └─ AWS_ROLE_ARN: arn:aws:iam::123456789:role/GitHubActionsTerraformRole    │
└───────────────────────────────────────────────────────────────────────────────┘
                                      ↓
                         GitHub OIDC Provider → AWS STS
                                      ↓
┌───────────────────────────────────────────────────────────────────────────────┐
│                           AWS ACCOUNT: 123456789012                           │
│                                                                               │
│  ┌─────────────────────────────────────────────────────────────────────────┐ │
│  │                      IAM OIDC PROVIDER                                  │ │
│  │  Provider: token.actions.githubusercontent.com                          │ │
│  │  Audience: sts.amazonaws.com                                            │ │
│  │  Thumbprint: 6938fd4d98bab03faadb97b34396831e3780aea1                  │ │
│  └─────────────────────────────────────────────────────────────────────────┘ │
│                                    ↓                                          │
│  ┌─────────────────────────────────────────────────────────────────────────┐ │
│  │                IAM ROLE: GitHubActionsTerraformRole                     │ │
│  │                                                                         │ │
│  │  Trust Policy:                                                          │ │
│  │    Principal: Federated OIDC Provider                                   │ │
│  │    Condition:                                                           │ │
│  │      - Audience: sts.amazonaws.com                                      │ │
│  │      - Subject: repo:profemzy/terraform-aws-*:ref:refs/heads/main      │ │
│  │                                                                         │ │
│  │  Attached Policies:                                                     │ │
│  │    ├─ AmazonEC2FullAccess                                               │ │
│  │    ├─ AmazonVPCFullAccess                                               │ │
│  │    ├─ AmazonS3FullAccess (limited to state bucket)                      │ │
│  │    └─ AmazonDynamoDBFullAccess (limited to lock table)                  │ │
│  └─────────────────────────────────────────────────────────────────────────┘ │
└───────────────────────────────────────────────────────────────────────────────┘
                                      ↓
┌───────────────────────────────────────────────────────────────────────────────┐
│                          AWS REGION: us-west-2                                │
│                                                                               │
│  ┌─────────────────────────────────────────────────────────────────────────┐ │
│  │                         AMAZON VPC: vpc-dev                             │ │
│  │                      CIDR Block: 10.1.0.0/16                            │ │
│  │                      DNS Hostnames: Enabled                             │ │
│  │                      DNS Resolution: Enabled                            │ │
│  │                                                                         │ │
│  │  ┌───────────────────────────────────────────────────────────────────┐ │ │
│  │  │           AVAILABILITY ZONE: us-west-2a                           │ │ │
│  │  │                                                                   │ │ │
│  │  │  ┌─────────────────────────────────────────────────────────────┐ │ │ │
│  │  │  │ Public Subnet: subnet-pub-2a                                │ │ │ │
│  │  │  │ CIDR: 10.1.1.0/24                                           │ │ │ │
│  │  │  │                                                             │ │ │ │
│  │  │  │  ┌──────────────────────────────────────────────────────┐  │ │ │ │
│  │  │  │  │ EC2 Instance: i-web-dev-001                          │  │ │ │ │
│  │  │  │  │                                                      │  │ │ │ │
│  │  │  │  │ - AMI: Amazon Linux 2023 (al2023-ami-2023.6)         │  │ │ │ │
│  │  │  │  │ - Instance Type: t3.micro (2 vCPU, 1GB RAM)          │  │ │ │ │
│  │  │  │  │ - EBS Volume: 8GB gp3 (encrypted)                    │  │ │ │ │
│  │  │  │  │ - User Data: web-init.sh (cloud-init)                │  │ │ │ │
│  │  │  │  │ - Key Pair: terraform-key                            │  │ │ │ │
│  │  │  │  │                                                      │  │ │ │ │
│  │  │  │  │ Network:                                             │  │ │ │ │
│  │  │  │  │  ├─ Private IP: 10.1.1.10                            │  │ │ │ │
│  │  │  │  │  ├─ Public IP: Auto-assigned                         │  │ │ │ │
│  │  │  │  │  ├─ Elastic IP: 54.x.x.x                             │  │ │ │ │
│  │  │  │  │  └─ Security Group: sg-web                           │  │ │ │ │
│  │  │  │  │                                                      │  │ │ │ │
│  │  │  │  │ Tags:                                                │  │ │ │ │
│  │  │  │  │  ├─ Name: tcl-dev-web-1                              │  │ │ │ │
│  │  │  │  │  ├─ Environment: dev                                 │  │ │ │ │
│  │  │  │  │  ├─ ManagedBy: Terraform                             │  │ │ │ │
│  │  │  │  │  └─ Project: terraform-on-aws-github-actions        │  │ │ │ │
│  │  │  │  └──────────────────────────────────────────────────────┘  │ │ │ │
│  │  │  │                                                             │ │ │ │
│  │  │  │  Route Table: rtb-public-2a                                │ │ │ │
│  │  │  │  ├─ 10.1.0.0/16 → local                                    │ │ │ │
│  │  │  │  └─ 0.0.0.0/0 → Internet Gateway (igw-dev)                 │ │ │ │
│  │  │  └─────────────────────────────────────────────────────────────┘ │ │ │
│  │  │                                                                   │ │ │
│  │  │  ┌─────────────────────────────────────────────────────────────┐ │ │ │
│  │  │  │ Private Subnet (Web): subnet-web-2a                         │ │ │ │
│  │  │  │ CIDR: 10.1.11.0/24                                          │ │ │ │
│  │  │  │ Route Table: rtb-private-2a                                 │ │ │ │
│  │  │  │  ├─ 10.1.0.0/16 → local                                     │ │ │ │
│  │  │  │  └─ 0.0.0.0/0 → NAT Gateway (nat-2a)                        │ │ │ │
│  │  │  └─────────────────────────────────────────────────────────────┘ │ │ │
│  │  │                                                                   │ │ │
│  │  │  ┌─────────────────────────────────────────────────────────────┐ │ │ │
│  │  │  │ Private Subnet (App): subnet-app-2a                         │ │ │ │
│  │  │  │ CIDR: 10.1.21.0/24                                          │ │ │ │
│  │  │  └─────────────────────────────────────────────────────────────┘ │ │ │
│  │  │                                                                   │ │ │
│  │  │  ┌─────────────────────────────────────────────────────────────┐ │ │ │
│  │  │  │ Private Subnet (DB): subnet-db-2a                           │ │ │ │
│  │  │  │ CIDR: 10.1.31.0/24                                          │ │ │ │
│  │  │  └─────────────────────────────────────────────────────────────┘ │ │ │
│  │  └───────────────────────────────────────────────────────────────────┘ │ │
│  │                                                                         │ │
│  │  ┌───────────────────────────────────────────────────────────────────┐ │ │
│  │  │           AVAILABILITY ZONE: us-west-2b                           │ │ │
│  │  │  (Mirror configuration of us-west-2a for HA)                     │ │ │
│  │  │  - Public Subnet: 10.1.2.0/24                                    │ │ │
│  │  │  - Private Web: 10.1.12.0/24                                     │ │ │
│  │  │  - Private App: 10.1.22.0/24                                     │ │ │
│  │  │  - Private DB: 10.1.32.0/24                                      │ │ │
│  │  └───────────────────────────────────────────────────────────────────┘ │ │
│  │                                                                         │ │
│  │  Network Resources:                                                    │ │
│  │  ┌─────────────────────────────────────────────────────────────────┐  │ │
│  │  │ Internet Gateway: igw-dev                                       │  │ │
│  │  │  └─ Attached to VPC                                             │  │ │
│  │  │  └─ Provides public subnet internet access                      │  │ │
│  │  └─────────────────────────────────────────────────────────────────┘  │ │
│  │  ┌─────────────────────────────────────────────────────────────────┐  │ │
│  │  │ NAT Gateway: nat-2a (in subnet-pub-2a)                          │  │ │
│  │  │  └─ Elastic IP: 52.x.x.x                                        │  │ │
│  │  │  └─ Enables private subnet outbound internet                    │  │ │
│  │  └─────────────────────────────────────────────────────────────────┘  │ │
│  │                                                                         │ │
│  │  Security Groups (Instance-level Firewalls):                           │ │
│  │  ┌─────────────────────────────────────────────────────────────────┐  │ │
│  │  │ sg-web (Attached to EC2 web instances)                          │  │ │
│  │  │  Ingress:                                                       │  │ │
│  │  │    ├─ Port 80/tcp ← 0.0.0.0/0 (HTTP from internet)              │  │ │
│  │  │    ├─ Port 443/tcp ← 0.0.0.0/0 (HTTPS from internet)            │  │ │
│  │  │    └─ Port 22/tcp ← 203.0.113.0/24 (SSH from admin)             │  │ │
│  │  │  Egress:                                                        │  │ │
│  │  │    └─ All traffic → 0.0.0.0/0                                   │  │ │
│  │  └─────────────────────────────────────────────────────────────────┘  │ │
│  │  ┌─────────────────────────────────────────────────────────────────┐  │ │
│  │  │ sg-app (Attached to app tier instances)                         │  │ │
│  │  │  Ingress:                                                       │  │ │
│  │  │    ├─ Port 8080/tcp ← sg-web (App traffic from web tier)        │  │ │
│  │  │    └─ Port 22/tcp ← sg-bastion (SSH from bastion)               │  │ │
│  │  │  Egress:                                                        │  │ │
│  │  │    └─ All traffic → 0.0.0.0/0 (via NAT)                         │  │ │
│  │  └─────────────────────────────────────────────────────────────────┘  │ │
│  │  ┌─────────────────────────────────────────────────────────────────┐  │ │
│  │  │ sg-db (Attached to database instances)                          │  │ │
│  │  │  Ingress:                                                       │  │ │
│  │  │    ├─ Port 3306/tcp ← sg-app (MySQL from app tier)              │  │ │
│  │  │    ├─ Port 5432/tcp ← sg-app (PostgreSQL from app)              │  │ │
│  │  │    └─ Port 22/tcp ← sg-bastion (SSH from bastion)               │  │ │
│  │  │  Egress:                                                        │  │ │
│  │  │    └─ HTTPS/443 → 0.0.0.0/0 (DB updates only)                   │  │ │
│  │  └─────────────────────────────────────────────────────────────────┘  │ │
│  └─────────────────────────────────────────────────────────────────────────┘ │
│                                                                               │
│  ┌─────────────────────────────────────────────────────────────────────────┐ │
│  │                    TERRAFORM STATE BACKEND                              │ │
│  │                                                                         │ │
│  │  ┌───────────────────────────────────────────────────────────────────┐ │ │
│  │  │ S3 Bucket: terraform-state-prod-123456                           │ │ │
│  │  │  Region: us-west-2                                               │ │ │
│  │  │                                                                  │ │ │
│  │  │  Objects:                                                        │ │ │
│  │  │  ├─ dev/terraform.tfstate (v1, v2, v3...)                        │ │ │
│  │  │  ├─ qa/terraform.tfstate                                         │ │ │
│  │  │  ├─ stage/terraform.tfstate                                      │ │ │
│  │  │  └─ prod/terraform.tfstate                                       │ │ │
│  │  │                                                                  │ │ │
│  │  │  Features:                                                       │ │ │
│  │  │  ✓ Versioning: Enabled                                          │ │ │
│  │  │  ✓ Encryption: AES256 (SSE-S3)                                  │ │ │
│  │  │  ✓ MFA Delete: Required                                         │ │ │
│  │  │  ✓ Public Access: Blocked (all 4 settings)                      │ │ │
│  │  │  ✓ Lifecycle: Old versions → Glacier (90 days)                  │ │ │
│  │  │  ✓ Object Lock: Compliance mode                                 │ │ │
│  │  │                                                                  │ │ │
│  │  │  Bucket Policy: Allow GitHubActionsTerraformRole only           │ │ │
│  │  └───────────────────────────────────────────────────────────────────┘ │ │
│  │                                                                         │ │
│  │  ┌───────────────────────────────────────────────────────────────────┐ │ │
│  │  │ DynamoDB Table: terraform-state-lock                             │ │ │
│  │  │  Region: us-west-2                                               │ │ │
│  │  │  Billing Mode: PAY_PER_REQUEST (on-demand)                       │ │ │
│  │  │                                                                  │ │ │
│  │  │  Schema:                                                         │ │ │
│  │  │    Partition Key: LockID (String)                               │ │ │
│  │  │                                                                  │ │ │
│  │  │  Sample Item:                                                    │ │ │
│  │  │  {                                                               │ │ │
│  │  │    "LockID": "terraform-state-prod/dev/terraform.tfstate-md5",  │ │ │
│  │  │    "Info": "{...workflow details...}",                          │ │ │
│  │  │    "Created": "2026-02-15T10:30:00Z",                           │ │ │
│  │  │    "Who": "github-actions[bot]"                                 │ │ │
│  │  │  }                                                               │ │ │
│  │  │                                                                  │ │ │
│  │  │  Features:                                                       │ │ │
│  │  │  ✓ Point-in-time Recovery: Enabled                              │ │ │
│  │  │  ✓ Encryption: AWS managed key                                  │ │ │
│  │  │  ✓ Continuous Backups: Enabled                                  │ │ │
│  │  └───────────────────────────────────────────────────────────────────┘ │ │
│  └─────────────────────────────────────────────────────────────────────────┘ │
│                                                                               │
│  Monitoring & Logging:                                                       │
│  ├─ CloudWatch Logs (EC2 instance logs)                                      │
│  ├─ CloudTrail (API call audit trail)                                        │
│  ├─ VPC Flow Logs (Network traffic analysis)                                 │
│  └─ AWS Config (Resource compliance)                                         │
└───────────────────────────────────────────────────────────────────────────────┘

Cost Breakdown (DEV):
- EC2 t3.micro:            $7.30/mo (730 hours)
- EBS gp3 8GB:             $0.64/mo
- Elastic IP:              $3.60/mo
- NAT Gateway:             $32.40/mo (730 hours + data)
- Data Transfer:           $5.00/mo
- S3 State Storage:        $0.50/mo
- DynamoDB On-Demand:      $0.50/mo
- GitHub Actions:          $0.00/mo (free tier)
Total:                     $49.94/mo

Savings vs Azure:          $46.00 - $49.94 = -$3.94/mo
Note: Prod environment savings more significant due to compute costs
```

---

## 3. Data Flow Diagram: OIDC Authentication

```
┌──────────────────────────────────────────────────────────────────────────────┐
│             GITHUB ACTIONS → AWS AUTHENTICATION FLOW (OIDC)                  │
│                         Step-by-Step Sequence                                │
└──────────────────────────────────────────────────────────────────────────────┘

Step 1: Workflow Trigger
────────────────────────
┌────────────────────────────────────────────┐
│  Developer Action                          │
│  - Push code to main branch                │
│  - Merge pull request                      │
│  - Manual workflow dispatch                │
└────────────────────────────────────────────┘
              ↓
┌────────────────────────────────────────────┐
│  GitHub                                    │
│  - Detects push event                      │
│  - Matches workflow trigger conditions     │
│  - Allocates runner (ubuntu-latest)        │
│  - Starts workflow execution               │
└────────────────────────────────────────────┘

Step 2: Request JWT Token
──────────────────────────
┌────────────────────────────────────────────┐
│  GitHub Actions Runner                     │
│  Job: plan-dev                             │
│  Step: Configure AWS Credentials           │
│                                            │
│  - uses: aws-actions/configure-aws-*@v4    │
│    with:                                   │
│      role-to-assume: ${{secrets.AWS_*}}    │
│      aws-region: us-west-2                 │
└────────────────────────────────────────────┘
              ↓
      Request JWT from OIDC Provider
              ↓
┌────────────────────────────────────────────┐
│  GitHub OIDC Provider                      │
│  URL: token.actions.githubusercontent.com  │
│                                            │
│  Generates JWT Token with Claims:         │
│  {                                         │
│    "iss": "https://token.actions.*",      │
│    "sub": "repo:profemzy/terraform-*:*",  │
│    "aud": "sts.amazonaws.com",            │
│    "ref": "refs/heads/main",              │
│    "sha": "abc123...",                    │
│    "repository": "profemzy/terraform-*",  │
│    "workflow": "Terraform CD",            │
│    "exp": 1708005000,  // 15 min validity │
│    "iat": 1708004100                      │
│  }                                         │
│                                            │
│  Token signed with GitHub private key      │
└────────────────────────────────────────────┘
              ↓
      JWT Token (Base64 encoded)
              ↓

Step 3: Present JWT to AWS STS
───────────────────────────────
┌────────────────────────────────────────────┐
│  GitHub Actions Runner                     │
│  Calls: AWS STS AssumeRoleWithWebIdentity  │
│                                            │
│  Parameters:                               │
│    RoleArn: arn:aws:iam::123:role/GitH*   │
│    WebIdentityToken: eyJhbG... (JWT)      │
│    RoleSessionName: GitHubActions-1234    │
│    DurationSeconds: 3600 (1 hour)         │
└────────────────────────────────────────────┘
              ↓
      HTTPS Request to AWS STS
              ↓
┌────────────────────────────────────────────┐
│  AWS Security Token Service (STS)          │
│  Region: us-west-2                         │
│  Endpoint: sts.us-west-2.amazonaws.com     │
└────────────────────────────────────────────┘
              ↓

Step 4: Validate JWT Token
───────────────────────────
┌────────────────────────────────────────────────────────────┐
│  AWS IAM - Token Validation                                │
│                                                            │
│  1. Verify JWT Signature                                  │
│     ├─ Fetch GitHub public key (JWKS endpoint)            │
│     ├─ Verify cryptographic signature                     │
│     └─ Confirm token not tampered                         │
│                                                            │
│  2. Check Token Claims                                     │
│     ├─ "aud": "sts.amazonaws.com" ✓                       │
│     ├─ "iss": "token.actions.githubusercontent.com" ✓     │
│     ├─ "exp": Not expired ✓                               │
│     └─ "iat": Issued at valid time ✓                      │
│                                                            │
│  3. Validate Trust Policy                                 │
│     IAM Role: GitHubActionsTerraformRole                  │
│     Trust Policy Conditions:                              │
│     {                                                      │
│       "StringEquals": {                                   │
│         "token.actions.*.com:aud": "sts.amazonaws.com"    │
│       },                                                  │
│       "StringLike": {                                     │
│         "token.actions.*.com:sub":                        │
│            "repo:profemzy/terraform-aws-*:ref:*"          │
│       }                                                   │
│     }                                                      │
│                                                            │
│  4. Repository Check                                       │
│     ├─ Matches: profemzy/terraform-aws-github-actions ✓   │
│     ├─ Branch: refs/heads/main ✓                          │
│     └─ Allowed by trust policy ✓                          │
│                                                            │
│  Result: ✅ AUTHORIZED                                     │
└────────────────────────────────────────────────────────────┘
              ↓

Step 5: Issue Temporary Credentials
────────────────────────────────────
┌────────────────────────────────────────────────────────────┐
│  AWS STS - Credential Generation                           │
│                                                            │
│  Generates Temporary Security Credentials:                │
│  {                                                        │
│    "Credentials": {                                       │
│      "AccessKeyId": "ASIAXYZ123456EXAMPLE",               │
│      "SecretAccessKey": "wJalrXUtnFEMI/K7MDENG/*",        │
│      "SessionToken": "IQoJb3JpZ2luX2VjENX//////////...",  │
│      "Expiration": "2026-02-15T11:30:00Z"                 │
│    },                                                     │
│    "AssumedRoleUser": {                                   │
│      "AssumedRoleId": "AROAXXXXXXXXX:GitHubActions-123",  │
│      "Arn": "arn:aws:sts::123:assumed-role/GitH*/..."    │
│    }                                                      │
│  }                                                        │
│                                                            │
│  Permissions (from IAM Role Policies):                    │
│  ├─ EC2: Full access (create, modify, terminate)          │
│  ├─ VPC: Full access (subnets, security groups, etc.)     │
│  ├─ S3: Limited to terraform-state-* bucket               │
│  └─ DynamoDB: Limited to terraform-state-lock table       │
│                                                            │
│  Session Duration: 1 hour (3600 seconds)                  │
│  Max Duration: 12 hours (configurable in role)            │
└────────────────────────────────────────────────────────────┘
              ↓
      Return credentials to runner
              ↓

Step 6: Configure AWS CLI/SDK
──────────────────────────────
┌────────────────────────────────────────────┐
│  GitHub Actions Runner                     │
│  aws-actions/configure-aws-credentials     │
│                                            │
│  Sets Environment Variables:               │
│  ├─ AWS_ACCESS_KEY_ID=ASIAXYZ...          │
│  ├─ AWS_SECRET_ACCESS_KEY=wJalrX...       │
│  ├─ AWS_SESSION_TOKEN=IQoJb3JpZ...        │
│  ├─ AWS_REGION=us-west-2                  │
│  └─ AWS_DEFAULT_REGION=us-west-2          │
│                                            │
│  Updates ~/.aws/credentials (temporary):   │
│  [default]                                 │
│  aws_access_key_id = ASIAXYZ...           │
│  aws_secret_access_key = wJalrX...        │
│  aws_session_token = IQoJb3JpZ...         │
└────────────────────────────────────────────┘
              ↓

Step 7: Terraform Execution
────────────────────────────
┌────────────────────────────────────────────────────────────┐
│  Terraform AWS Provider                                    │
│                                                            │
│  provider "aws" {                                          │
│    region = "us-west-2"                                    │
│    # Credentials auto-loaded from environment variables    │
│  }                                                         │
│                                                            │
│  terraform init                                            │
│    ├─ Connects to S3: terraform-state-prod-123456         │
│    ├─ Downloads state file: dev/terraform.tfstate          │
│    ├─ Acquires lock in DynamoDB: terraform-state-lock     │
│    └─ Downloads provider plugins                           │
│                                                            │
│  terraform plan -var-file=dev.tfvars                       │
│    ├─ Reads current state from S3                          │
│    ├─ Queries AWS APIs for resource state                  │
│    │  (EC2, VPC, Security Groups, etc.)                    │
│    ├─ Compares desired vs actual state                     │
│    └─ Generates execution plan                             │
│                                                            │
│  terraform apply                                           │
│    ├─ Executes planned changes via AWS APIs                │
│    │  - CreateVPC, CreateSubnet, RunInstances, etc.        │
│    ├─ Updates state file with new resource IDs             │
│    ├─ Uploads new state to S3                              │
│    └─ Releases DynamoDB lock                               │
└────────────────────────────────────────────────────────────┘
              ↓

Step 8: Audit Trail
────────────────────
┌────────────────────────────────────────────────────────────┐
│  AWS CloudTrail                                            │
│  All API calls are logged:                                │
│                                                            │
│  Event: AssumeRoleWithWebIdentity                         │
│  {                                                        │
│    "eventTime": "2026-02-15T10:30:00Z",                   │
│    "eventName": "AssumeRoleWithWebIdentity",              │
│    "userIdentity": {                                      │
│      "type": "WebIdentityUser",                           │
│      "principalId": "arn:aws:sts::123:...",               │
│      "userName": "GitHubActions-1234"                     │
│    },                                                     │
│    "requestParameters": {                                 │
│      "roleArn": "arn:aws:iam::123:role/GitH*",            │
│      "roleSessionName": "GitHubActions-1234"              │
│    },                                                     │
│    "sourceIPAddress": "140.82.112.x" // GitHub IP        │
│  }                                                        │
│                                                            │
│  Event: RunInstances (Create EC2)                         │
│  Event: CreateSecurityGroup                               │
│  Event: PutObject (S3 state upload)                       │
│  ... (all subsequent API calls logged)                    │
└────────────────────────────────────────────────────────────┘

Step 9: Credentials Expiry
───────────────────────────
┌────────────────────────────────────────────┐
│  After 1 Hour (3600 seconds)               │
│                                            │
│  ⏰ Credentials automatically expire        │
│  ❌ Further AWS API calls rejected          │
│  🔒 No manual revocation needed             │
│  ♻️  New workflow run gets fresh credentials│
└────────────────────────────────────────────┘

SECURITY BENEFITS
═════════════════
✅ No long-lived credentials
   - Credentials expire after 1 hour
   - Cannot be extracted and reused

✅ No secrets in repository
   - Only IAM role ARN stored (public info)
   - No AWS_ACCESS_KEY_ID or AWS_SECRET_ACCESS_KEY

✅ Repository-level access control
   - Trust policy restricts to specific repo
   - Can restrict to specific branches
   - Can restrict to specific workflows

✅ Automatic rotation
   - Every workflow run gets fresh credentials
   - No manual rotation needed

✅ Audit trail
   - CloudTrail logs all authentications
   - Can track which workflows accessed what
   - Can detect unauthorized access attempts

✅ Least privilege
   - IAM role has minimal required permissions
   - Can use SCPs for additional restrictions
   - Can use permission boundaries

COMPARISON TO TRADITIONAL APPROACH
═══════════════════════════════════
❌ Traditional (IAM User Keys):
   - Long-lived credentials (no expiry)
   - Stored as GitHub secrets
   - Risk of credential leak
   - Manual rotation required
   - Hard to audit who accessed when

✅ Modern (OIDC):
   - Short-lived credentials (1 hour)
   - No credentials stored
   - Token-based authentication
   - Automatic rotation
   - Full audit trail
```

This is a **comprehensive migration presentation** with 14 slides covering:
1. Executive Summary
2. Current Azure Architecture
3. Target AWS Architecture
4. Service Mapping
5. Multi-Environment Flow
6. OIDC Authentication
7. State Management
8. CI/CD Comparison
9. Security Architecture
10. Cost Analysis
11. Migration Roadmap
12. Risk Management
13. Success Metrics
14. Conclusion

The presentation includes detailed ASCII diagrams that can be converted to PowerPoint, PDF, or used directly in Markdown-compatible viewers. Would you like me to:
1. Create additional specific diagrams?
2. Export this to a different format?
3. Create executive summary slides?
4. Add more technical depth to any section?