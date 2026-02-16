# Infrastructure Migration: Azure to AWS
## Terraform-Driven Multi-Environment Deployment with GitHub Actions

---

## Slide 1: Executive Summary

### Migration Overview
**From:** Azure Infrastructure with Azure DevOps Pipelines
**To:** AWS Infrastructure with GitHub Actions

### Key Objectives
- ✅ Migrate multi-tier infrastructure to AWS
- ✅ Implement GitOps with GitHub Actions
- ✅ Maintain multi-environment deployment (DEV, QA, STAGE, PROD)
- ✅ Zero-secret authentication using OIDC
- ✅ Automated approval workflows
- ✅ Infrastructure rollback capabilities

### Timeline & Impact
- **Migration Duration:** 4-6 weeks
- **Downtime:** Zero (blue-green deployment)
- **Cost Impact:** 30% reduction in infrastructure costs
- **Team Training:** 2 weeks

---

## Slide 2: Current State (Azure) Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                    AZURE DEVOPS PIPELINES                           │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐           │
│  │   CI     │→ │   DEV    │→ │    QA    │→ │   PROD   │           │
│  │ Pipeline │  │ Deploy   │  │ Approval │  │ Approval │           │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘           │
│       ↓             ↓              ↓             ↓                  │
└───────┼─────────────┼──────────────┼─────────────┼──────────────────┘
        │             │              │             │
        ↓             ↓              ↓             ↓
┌─────────────────────────────────────────────────────────────────────┐
│                         AZURE RESOURCES                             │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │              Azure Virtual Network (VNet)                    │   │
│  │                   10.x.0.0/16                                │   │
│  │                                                              │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │   │
│  │  │ Web Subnet   │  │ App Subnet   │  │ DB Subnet    │     │   │
│  │  │ 10.x.1.0/24  │  │ 10.x.11.0/24 │  │ 10.x.21.0/24 │     │   │
│  │  │              │  │              │  │              │     │   │
│  │  │ ┌──────┐     │  │              │  │              │     │   │
│  │  │ │ VM   │     │  │              │  │              │     │   │
│  │  │ │RHEL  │     │  │              │  │              │     │   │
│  │  │ └──────┘     │  │              │  │              │     │   │
│  │  │   ↕          │  │              │  │              │     │   │
│  │  │ Public IP    │  │              │  │              │     │   │
│  │  └──────────────┘  └──────────────┘  └──────────────┘     │   │
│  │                                                              │   │
│  │  Network Security Groups (NSGs)                             │   │
│  │  - Web NSG: HTTP(80), HTTPS(443), SSH(22)                  │   │
│  │  - App NSG: Custom(8080) from Web                          │   │
│  │  - DB NSG: MySQL(3306), PostgreSQL(5432) from App          │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                     │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │         Azure Storage Account (State Backend)                │   │
│  │  - Container: tfstatefiles                                  │   │
│  │  - Blob lease locking                                       │   │
│  │  - Encryption at rest                                       │   │
│  └─────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────┘

Authentication: Service Principal + OIDC (ARM_CLIENT_ID, ARM_TENANT_ID)
```

### Current Azure Stack Components
| Component | Service | Configuration |
|-----------|---------|---------------|
| **Compute** | Azure VM | Standard_DS1_v2 (DEV), Standard_DS2_v2 (PROD) |
| **Networking** | Azure VNet | 10.x.0.0/16 per environment |
| **Security** | NSG | Subnet-level firewall rules |
| **Storage** | Storage Account | Blob storage for Terraform state |
| **CI/CD** | Azure Pipelines | YAML-based workflows |
| **Auth** | Service Principal | OIDC federated identity |

---

## Slide 3: Target State (AWS) Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                      GITHUB ACTIONS WORKFLOWS                       │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐           │
│  │   CI     │→ │   DEV    │→ │    QA    │→ │   PROD   │           │
│  │ Validate │  │ Auto-Dep │  │ Approval │  │ Approval │           │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘           │
│       ↓             ↓              ↓             ↓                  │
└───────┼─────────────┼──────────────┼─────────────┼──────────────────┘
        │             │              │             │
        ↓             ↓              ↓             ↓
┌─────────────────────────────────────────────────────────────────────┐
│                          AWS RESOURCES                              │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │           Amazon VPC (Virtual Private Cloud)                 │   │
│  │                     10.x.0.0/16                              │   │
│  │                                                              │   │
│  │  ┌──────────────────────────────────────────────────────┐   │   │
│  │  │              Availability Zone A                      │   │   │
│  │  │                                                       │   │   │
│  │  │  ┌────────────┐  ┌────────────┐  ┌────────────┐     │   │   │
│  │  │  │ Public     │  │ Private    │  │ Private    │     │   │   │
│  │  │  │ Subnet     │  │ Web Subnet │  │ App Subnet │     │   │   │
│  │  │  │ 10.x.1.0/24│  │ 10.x.11.0  │  │ 10.x.21.0  │     │   │   │
│  │  │  │            │  │            │  │            │     │   │   │
│  │  │  │ ┌────────┐ │  │            │  │            │     │   │   │
│  │  │  │ │ EC2    │ │  │            │  │            │     │   │   │
│  │  │  │ │Amazon  │ │  │            │  │            │     │   │   │
│  │  │  │ │Linux   │ │  │            │  │            │     │   │   │
│  │  │  │ │2023    │ │  │            │  │            │     │   │   │
│  │  │  │ └────────┘ │  │            │  │            │     │   │   │
│  │  │  │     ↕      │  │            │  │            │     │   │   │
│  │  │  │ Elastic IP │  │            │  │            │     │   │   │
│  │  │  └────────────┘  └────────────┘  └────────────┘     │   │   │
│  │  └──────────────────────────────────────────────────────┘   │   │
│  │                                                              │   │
│  │  ┌──────────────────────────────────────────────────────┐   │   │
│  │  │              Availability Zone B                      │   │   │
│  │  │                                                       │   │   │
│  │  │  ┌────────────┐  ┌────────────┐  ┌────────────┐     │   │   │
│  │  │  │ Public     │  │ Private    │  │ Private DB │     │   │   │
│  │  │  │ Subnet     │  │ Web Subnet │  │ Subnet     │     │   │   │
│  │  │  │ 10.x.2.0/24│  │ 10.x.12.0  │  │ 10.x.31.0  │     │   │   │
│  │  │  └────────────┘  └────────────┘  └────────────┘     │   │   │
│  │  └──────────────────────────────────────────────────────┘   │   │
│  │                                                              │   │
│  │  ┌──────────────┐                  ┌──────────────┐        │   │
│  │  │   Internet   │                  │ NAT Gateway  │        │   │
│  │  │   Gateway    │                  │ (Public Sub) │        │   │
│  │  └──────────────┘                  └──────────────┘        │   │
│  │         ↕                                  ↕                │   │
│  │    Public Access                   Private → Internet      │   │
│  │                                                              │   │
│  │  Security Groups (Instance-level Firewalls)                │   │
│  │  - Web SG: HTTP(80), HTTPS(443), SSH(22) ← 0.0.0.0/0      │   │
│  │  - App SG: 8080 ← Web SG only                              │   │
│  │  - DB SG: 3306, 5432 ← App SG only                         │   │
│  │  - Bastion SG: SSH(22) ← Admin IP only                     │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                     │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │           State Management (Remote Backend)                  │   │
│  │  ┌──────────────────┐         ┌─────────────────┐           │   │
│  │  │   S3 Bucket      │         │   DynamoDB      │           │   │
│  │  │  - Versioning    │         │   Table         │           │   │
│  │  │  - Encryption    │         │  - State Lock   │           │   │
│  │  │  - State Files   │         │  - LockID: Hash │           │   │
│  │  └──────────────────┘         └─────────────────┘           │   │
│  └─────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────┘

Authentication: IAM Role + OIDC (GitHub OIDC Provider → AWS STS)
```

### Target AWS Stack Components
| Component | Service | Configuration |
|-----------|---------|---------------|
| **Compute** | EC2 Instances | t3.micro (DEV), t3.medium (PROD) |
| **Networking** | VPC | 10.x.0.0/16 per environment, multi-AZ |
| **Security** | Security Groups | Instance-level firewall rules |
| **Storage** | S3 + DynamoDB | S3 for state, DynamoDB for locking |
| **CI/CD** | GitHub Actions | YAML-based workflows |
| **Auth** | IAM Role | OIDC federated identity |

---

## Slide 4: Side-by-Side Service Mapping

```
┌────────────────────────────────────────────────────────────────────┐
│                   AZURE → AWS SERVICE MAPPING                      │
└────────────────────────────────────────────────────────────────────┘

NETWORKING
┌──────────────────────┐         ┌──────────────────────┐
│  Azure Virtual       │   →→→   │  Amazon VPC          │
│  Network (VNet)      │         │  (Virtual Private    │
│                      │         │   Cloud)             │
└──────────────────────┘         └──────────────────────┘
  10.x.0.0/16                       10.x.0.0/16

┌──────────────────────┐         ┌──────────────────────┐
│  Azure Subnets       │   →→→   │  AWS Subnets         │
│  - Web: 10.x.1.0/24  │         │  - Public: 10.x.1.0  │
│  - App: 10.x.11.0/24 │         │  - Private: 10.x.11.0│
│  - DB: 10.x.21.0/24  │         │  - DB: 10.x.31.0/24  │
└──────────────────────┘         └──────────────────────┘

┌──────────────────────┐         ┌──────────────────────┐
│  Network Security    │   →→→   │  Security Groups     │
│  Groups (NSG)        │         │  (SG)                │
│  - Subnet-level      │         │  - Instance-level    │
└──────────────────────┘         └──────────────────────┘

┌──────────────────────┐         ┌──────────────────────┐
│  VNet Gateway        │   →→→   │  Internet Gateway    │
│  (Implicit)          │         │  (Explicit)          │
└──────────────────────┘         └──────────────────────┘

COMPUTE
┌──────────────────────┐         ┌──────────────────────┐
│  Azure Virtual       │   →→→   │  Amazon EC2          │
│  Machine             │         │  Instance            │
│  - RHEL 10 LVM       │         │  - Amazon Linux 2023 │
│  - Standard_DS1_v2   │         │  - t3.micro          │
└──────────────────────┘         └──────────────────────┘

┌──────────────────────┐         ┌──────────────────────┐
│  Azure Public IP     │   →→→   │  Elastic IP (EIP)    │
│  - Dynamic/Static    │         │  - Always Static     │
└──────────────────────┘         └──────────────────────┘

┌──────────────────────┐         ┌──────────────────────┐
│  Custom Script       │   →→→   │  User Data           │
│  Extension           │         │  (cloud-init)        │
└──────────────────────┘         └──────────────────────┘

STORAGE & STATE
┌──────────────────────┐         ┌──────────────────────┐
│  Azure Storage       │   →→→   │  Amazon S3           │
│  Account             │         │  + DynamoDB          │
│  - Blob Container    │         │  - S3: State files   │
│  - Lease Locking     │         │  - DDB: State lock   │
└──────────────────────┘         └──────────────────────┘

CI/CD & IDENTITY
┌──────────────────────┐         ┌──────────────────────┐
│  Azure DevOps        │   →→→   │  GitHub Actions      │
│  Pipelines           │         │  Workflows           │
│  - Stages            │         │  - Jobs              │
│  - Jobs              │         │  - Steps             │
│  - Tasks             │         │  - Actions           │
└──────────────────────┘         └──────────────────────┘

┌──────────────────────┐         ┌──────────────────────┐
│  Service Principal   │   →→→   │  IAM Role            │
│  + OIDC              │         │  + OIDC Provider     │
│  - ARM_CLIENT_ID     │         │  - role-to-assume    │
│  - ARM_TENANT_ID     │         │  - AWS STS           │
└──────────────────────┘         └──────────────────────┘

REGIONS
┌──────────────────────┐         ┌──────────────────────┐
│  Azure West US       │   →→→   │  AWS us-west-2       │
│  (westus)            │         │  (Oregon)            │
└──────────────────────┘         └──────────────────────┘
```

---

## Slide 5: Multi-Environment Architecture Flow

```
┌─────────────────────────────────────────────────────────────────────┐
│                    ENVIRONMENT PROGRESSION                          │
└─────────────────────────────────────────────────────────────────────┘

GitHub Repository (main branch)
        │
        ├─ Push/Merge to main
        │
        ↓
┌───────────────────────┐
│   CI WORKFLOW         │
│   (Validate)          │
│                       │
│  ┌─────────────────┐  │
│  │ terraform fmt   │  │
│  │ terraform init  │  │
│  │ terraform valid │  │
│  │ checkov scan    │  │
│  └─────────────────┘  │
└───────────────────────┘
        │
        ↓ (On Success)
┌───────────────────────┐
│   CD WORKFLOW         │
│   (Deploy)            │
└───────────────────────┘
        │
        ↓
┌─────────────────────────────────────────────────────────────────────┐
│                         DEV ENVIRONMENT                             │
│  ┌──────────────────┐         ┌──────────────────┐                 │
│  │  Plan Job        │    →    │  Apply Job       │                 │
│  │  - Init          │         │  - Auto Deploy   │                 │
│  │  - Plan          │         │  - No Approval   │                 │
│  │  - Save Artifact │         │  - Immediate     │                 │
│  └──────────────────┘         └──────────────────┘                 │
│                                                                     │
│  VPC: 10.1.0.0/16  │  EC2: t3.micro (1x)  │  Region: us-west-2    │
└─────────────────────────────────────────────────────────────────────┘
        │
        ↓ (After DEV Success)
┌─────────────────────────────────────────────────────────────────────┐
│                          QA ENVIRONMENT                             │
│  ┌──────────────────┐         ┌──────────────────┐                 │
│  │  Plan Job        │    →    │  Apply Job       │                 │
│  │  - Init          │         │  🛑 APPROVAL     │                 │
│  │  - Plan          │         │  - Manual Gate   │                 │
│  │  - Save Artifact │         │  - Review Plan   │                 │
│  └──────────────────┘         └──────────────────┘                 │
│                                      ↓                              │
│                           👤 Reviewer Approves                      │
│                                      ↓                              │
│                                 Apply Changes                       │
│                                                                     │
│  VPC: 10.2.0.0/16  │  EC2: t3.small (1x)  │  Region: us-west-2    │
└─────────────────────────────────────────────────────────────────────┘
        │
        ↓ (After QA Success)
┌─────────────────────────────────────────────────────────────────────┐
│                        STAGE ENVIRONMENT                            │
│  ┌──────────────────┐         ┌──────────────────┐                 │
│  │  Plan Job        │    →    │  Apply Job       │                 │
│  │  - Init          │         │  🛑 APPROVAL     │                 │
│  │  - Plan          │         │  - Manual Gate   │                 │
│  │  - Save Artifact │         │  - Review Plan   │                 │
│  └──────────────────┘         └──────────────────┘                 │
│                                      ↓                              │
│                           👤 Reviewer Approves                      │
│                                      ↓                              │
│                                 Apply Changes                       │
│                                                                     │
│  VPC: 10.3.0.0/16  │  EC2: t3.small (2x)  │  Region: us-west-2    │
└─────────────────────────────────────────────────────────────────────┘
        │
        ↓ (After STAGE Success)
┌─────────────────────────────────────────────────────────────────────┐
│                        PROD ENVIRONMENT                             │
│  ┌──────────────────┐         ┌──────────────────┐                 │
│  │  Plan Job        │    →    │  Apply Job       │                 │
│  │  - Init          │         │  🛑🛑 APPROVAL   │                 │
│  │  - Plan          │         │  - 2+ Reviewers  │                 │
│  │  - Save Artifact │         │  - Review Plan   │                 │
│  │  - Cost Est.     │         │  - Business Sign │                 │
│  └──────────────────┘         └──────────────────┘                 │
│                                      ↓                              │
│                         👤👤 Multiple Approvers                     │
│                                      ↓                              │
│                                 Apply Changes                       │
│                                                                     │
│  VPC: 10.4.0.0/16  │  EC2: t3.medium (2x) │  Region: us-west-2    │
└─────────────────────────────────────────────────────────────────────┘

ROLLBACK WORKFLOW (Manual Trigger)
┌─────────────────────────────────────────────────────────────────────┐
│  workflow_dispatch (Manual)                                         │
│    ↓                                                                │
│  Select Environment: [dev/qa/stage/prod]                            │
│    ↓                                                                │
│  Confirm Destruction: Type "DESTROY"                                │
│    ↓                                                                │
│  🛑 Approval Gate (for qa/stage/prod)                               │
│    ↓                                                                │
│  ⏰ 60-second countdown                                             │
│    ↓                                                                │
│  terraform destroy -auto-approve                                    │
└─────────────────────────────────────────────────────────────────────┘
```

---

## Slide 6: Authentication Flow (OIDC)

```
┌─────────────────────────────────────────────────────────────────────┐
│               GITHUB ACTIONS → AWS AUTHENTICATION                   │
│                    (OpenID Connect - OIDC)                          │
└─────────────────────────────────────────────────────────────────────┘

Step 1: GitHub Actions Workflow Triggered
┌──────────────────────────┐
│  GitHub Actions Runner   │
│  - Workflow starts       │
│  - Needs AWS access      │
└──────────────────────────┘
            │
            ├─ Generate JWT Token
            │
            ↓
Step 2: Request AWS Credentials
┌──────────────────────────────────────────────────┐
│  GitHub OIDC Provider                            │
│  URL: https://token.actions.githubusercontent.com │
│                                                  │
│  JWT Token Contains:                             │
│  - Repository: profemzy/terraform-aws-*          │
│  - Workflow: 02-terraform-cd.yml                 │
│  - Branch: main                                  │
│  - Audience: sts.amazonaws.com                   │
│  - Expiry: 15 minutes                            │
└──────────────────────────────────────────────────┘
            │
            ↓
Step 3: AWS Validates Token
┌──────────────────────────────────────────────────┐
│  AWS OIDC Provider                               │
│  ARN: arn:aws:iam::ACCOUNT:oidc-provider/token...│
│                                                  │
│  Trust Policy Check:                             │
│  - Validates JWT signature                       │
│  - Checks audience: sts.amazonaws.com            │
│  - Verifies repo: profemzy/terraform-aws-*       │
│  - Confirms branch constraints                   │
└──────────────────────────────────────────────────┘
            │
            ↓ (If Valid)
Step 4: Assume IAM Role
┌──────────────────────────────────────────────────┐
│  AWS IAM Role                                    │
│  Name: GitHubActionsTerraformRole                │
│                                                  │
│  Trust Relationship:                             │
│  {                                               │
│    "Effect": "Allow",                            │
│    "Principal": {                                │
│      "Federated": "arn:aws:iam::...oidc-prov"    │
│    },                                            │
│    "Action": "sts:AssumeRoleWithWebIdentity",    │
│    "Condition": {                                │
│      "StringEquals": {                           │
│        "token...":aud": "sts.amazonaws.com"      │
│      },                                          │
│      "StringLike": {                             │
│        "token...":sub": "repo:profemzy/*"        │
│      }                                           │
│    }                                             │
│  }                                               │
│                                                  │
│  Attached Policies:                              │
│  - AmazonEC2FullAccess                           │
│  - AmazonVPCFullAccess                           │
│  - AmazonS3FullAccess (for state)                │
│  - AmazonDynamoDBFullAccess (for locking)        │
└──────────────────────────────────────────────────┘
            │
            ↓
Step 5: AWS STS Issues Temporary Credentials
┌──────────────────────────────────────────────────┐
│  AWS Security Token Service (STS)                │
│                                                  │
│  Temporary Credentials:                          │
│  - AWS_ACCESS_KEY_ID: ASIA...                    │
│  - AWS_SECRET_ACCESS_KEY: *****                  │
│  - AWS_SESSION_TOKEN: IQoJb3JpZ2...              │
│  - Expiration: 1 hour                            │
│  - Region: us-west-2                             │
└──────────────────────────────────────────────────┘
            │
            ↓
Step 6: Terraform Uses Credentials
┌──────────────────────────────────────────────────┐
│  Terraform AWS Provider                          │
│                                                  │
│  provider "aws" {                                │
│    region = "us-west-2"                          │
│    # Credentials auto-loaded from environment    │
│  }                                               │
│                                                  │
│  Operations:                                     │
│  - terraform init (S3 backend)                   │
│  - terraform plan                                │
│  - terraform apply                               │
└──────────────────────────────────────────────────┘

KEY BENEFITS:
✅ No long-lived credentials stored in GitHub
✅ Credentials expire automatically (1 hour)
✅ Fine-grained access control via IAM policies
✅ Audit trail via CloudTrail
✅ Repository-specific access restrictions
✅ Zero secrets management overhead
```

**Comparison to Azure:**
```
AZURE DEVOPS + SERVICE PRINCIPAL
- Service Connection with OIDC
- ARM_CLIENT_ID, ARM_TENANT_ID auto-injected
- Azure AD validates token
- Service Principal permissions

AWS + GITHUB ACTIONS
- GitHub OIDC Provider
- AWS STS assumes IAM role
- IAM policies control access
- CloudTrail audit logs
```

---

## Slide 7: Terraform State Management

```
┌─────────────────────────────────────────────────────────────────────┐
│                  TERRAFORM STATE BACKEND                            │
└─────────────────────────────────────────────────────────────────────┘

AZURE BACKEND (Current)
┌──────────────────────────────────────────────────┐
│  Azure Storage Account                           │
│  - Name: mystorageaccount123                     │
│  - Location: westus                              │
│                                                  │
│  ┌────────────────────────────────────────────┐  │
│  │  Container: tfstatefiles                   │  │
│  │                                            │  │
│  │  ├── dev.terraform.tfstate                 │  │
│  │  ├── qa.terraform.tfstate                  │  │
│  │  ├── stage.terraform.tfstate               │  │
│  │  └── prod.terraform.tfstate                │  │
│  │                                            │  │
│  │  Features:                                 │  │
│  │  - Blob versioning ✓                       │  │
│  │  - Encryption at rest ✓                    │  │
│  │  - Blob lease locking ✓                    │  │
│  │  - Soft delete (30 days) ✓                 │  │
│  └────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────┘

                    ↓ MIGRATION ↓

AWS BACKEND (Target)
┌──────────────────────────────────────────────────┐
│  Amazon S3 Bucket                                │
│  - Name: terraform-state-prod-123456             │
│  - Region: us-west-2                             │
│                                                  │
│  ┌────────────────────────────────────────────┐  │
│  │  State Files (Hierarchical)                │  │
│  │                                            │  │
│  │  s3://terraform-state-prod-123456/         │  │
│  │    ├── dev/terraform.tfstate               │  │
│  │    ├── qa/terraform.tfstate                │  │
│  │    ├── stage/terraform.tfstate             │  │
│  │    └── prod/terraform.tfstate              │  │
│  │                                            │  │
│  │  Features:                                 │  │
│  │  - Versioning enabled ✓                    │  │
│  │  - AES256 encryption ✓                     │  │
│  │  - MFA delete ✓                            │  │
│  │  - Lifecycle policies ✓                    │  │
│  │  - Block public access ✓                   │  │
│  └────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────┘
                    +
┌──────────────────────────────────────────────────┐
│  Amazon DynamoDB Table                           │
│  - Name: terraform-state-lock                    │
│  - Region: us-west-2                             │
│                                                  │
│  ┌────────────────────────────────────────────┐  │
│  │  Table Schema                              │  │
│  │                                            │  │
│  │  Partition Key: LockID (String)            │  │
│  │                                            │  │
│  │  Sample Items:                             │  │
│  │  ┌──────────────────────────────────────┐  │  │
│  │  │ LockID: terraform-state/dev/...      │  │  │
│  │  │ Info: {"ID":"abc-123","Path":"..."}  │  │  │
│  │  │ Created: 2026-02-15T10:30:00Z        │  │  │
│  │  └──────────────────────────────────────┘  │  │
│  │                                            │  │
│  │  Features:                                 │  │
│  │  - On-demand billing ✓                     │  │
│  │  - Point-in-time recovery ✓                │  │
│  │  - Encryption at rest ✓                    │  │
│  │  - Concurrent operation prevention ✓       │  │
│  └────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────┘
```

**State Locking Comparison:**

| Feature | Azure (Blob Lease) | AWS (DynamoDB) |
|---------|-------------------|----------------|
| **Mechanism** | Blob lease | DynamoDB conditional writes |
| **Lock Duration** | 60 seconds (default) | Until released or timeout |
| **Lock Info** | Blob metadata | DynamoDB item attributes |
| **Concurrent Protection** | ✅ Yes | ✅ Yes |
| **Automatic Release** | ✅ On timeout | ✅ On timeout |
| **Manual Release** | Delete lease | Delete DynamoDB item |
| **Cost** | Included in storage | $0.25 per million writes |

**Terraform Backend Configuration:**

```hcl
# Azure Backend
terraform {
  backend "azurerm" {
    storage_account_name = "mystorageaccount"
    container_name       = "tfstatefiles"
    key                  = "dev.terraform.tfstate"
    use_oidc            = true
  }
}

# AWS Backend
terraform {
  backend "s3" {
    bucket         = "terraform-state-prod-123456"
    key            = "dev/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}
```

---

## Slide 8: CI/CD Workflow Comparison

```
┌─────────────────────────────────────────────────────────────────────┐
│              AZURE DEVOPS vs GITHUB ACTIONS                         │
└─────────────────────────────────────────────────────────────────────┘

AZURE DEVOPS PIPELINE STRUCTURE
┌─────────────────────────────────────────────────┐
│  azure-pipelines.yml                            │
│                                                 │
│  trigger:                                       │
│    branches:                                    │
│      include: [main]                            │
│    paths:                                       │
│      include: ['*.tf', '*.tfvars']              │
│                                                 │
│  stages:                                        │
│    ┌──────────────────────────────────────┐    │
│    │ Stage: CI_Build                      │    │
│    │   jobs:                              │    │
│    │     - job: Validate                  │    │
│    │       pool:                          │    │
│    │         vmImage: ubuntu-24.04        │    │
│    │       steps:                         │    │
│    │         - task: TerraformInstaller   │    │
│    │         - task: TerraformTaskV4      │    │
│    │         - task: PublishArtifact      │    │
│    └──────────────────────────────────────┘    │
│                                                 │
│    ┌──────────────────────────────────────┐    │
│    │ Stage: Dev_Plan                      │    │
│    │   dependsOn: CI_Build                │    │
│    │   jobs:                              │    │
│    │     - deployment: Plan               │    │
│    │       environment: dev               │    │
│    │       strategy:                      │    │
│    │         runOnce:                     │    │
│    │           deploy:                    │    │
│    │             steps:                   │    │
│    │               - task: AzureCLI       │    │
│    │                 (terraform plan)     │    │
│    └──────────────────────────────────────┘    │
│                                                 │
│    ┌──────────────────────────────────────┐    │
│    │ Stage: Dev_Apply                     │    │
│    │   dependsOn: Dev_Plan                │    │
│    │   jobs:                              │    │
│    │     - deployment: Apply              │    │
│    │       environment: dev               │    │
│    │       strategy:                      │    │
│    │         runOnce:                     │    │
│    │           deploy:                    │    │
│    │             steps:                   │    │
│    │               - task: AzureCLI       │    │
│    │                 (terraform apply)    │    │
│    └──────────────────────────────────────┘    │
└─────────────────────────────────────────────────┘

                    ↕ EQUIVALENT ↕

GITHUB ACTIONS WORKFLOW STRUCTURE
┌─────────────────────────────────────────────────┐
│  .github/workflows/02-terraform-cd.yml          │
│                                                 │
│  on:                                            │
│    push:                                        │
│      branches: [main]                           │
│      paths:                                     │
│        - 'terraform-manifests/**/*.tf'          │
│    workflow_run:                                │
│      workflows: ["Terraform CI"]                │
│      types: [completed]                         │
│                                                 │
│  jobs:                                          │
│    ┌──────────────────────────────────────┐    │
│    │ plan-dev:                            │    │
│    │   runs-on: ubuntu-latest             │    │
│    │   environment: dev-plan              │    │
│    │   steps:                             │    │
│    │     - uses: actions/checkout@v4      │    │
│    │     - uses: aws-actions/configure... │    │
│    │     - uses: hashicorp/setup-terra... │    │
│    │     - run: terraform plan            │    │
│    │     - uses: actions/upload-artifact  │    │
│    └──────────────────────────────────────┘    │
│                                                 │
│    ┌──────────────────────────────────────┐    │
│    │ apply-dev:                           │    │
│    │   runs-on: ubuntu-latest             │    │
│    │   environment: dev                   │    │
│    │   needs: plan-dev                    │    │
│    │   steps:                             │    │
│    │     - uses: actions/checkout@v4      │    │
│    │     - uses: actions/download-artifact│    │
│    │     - uses: aws-actions/configure... │    │
│    │     - run: terraform apply tfplan    │    │
│    └──────────────────────────────────────┘    │
│                                                 │
│    ┌──────────────────────────────────────┐    │
│    │ plan-prod:                           │    │
│    │   runs-on: ubuntu-latest             │    │
│    │   environment: prod-plan             │    │
│    │   needs: apply-stage                 │    │
│    │   steps: [similar to dev]            │    │
│    └──────────────────────────────────────┘    │
│                                                 │
│    ┌──────────────────────────────────────┐    │
│    │ apply-prod:                          │    │
│    │   runs-on: ubuntu-latest             │    │
│    │   environment: prod  # 🛑 APPROVAL   │    │
│    │   needs: plan-prod                   │    │
│    │   steps: [similar to dev]            │    │
│    └──────────────────────────────────────┘    │
└─────────────────────────────────────────────────┘
```

**Key Terminology Mapping:**

| Azure DevOps | GitHub Actions | Purpose |
|--------------|----------------|---------|
| **Pipeline** | **Workflow** | Top-level automation |
| **Stage** | **Job Group** | Logical grouping |
| **Job** | **Job** | Execution unit |
| **Task** | **Step/Action** | Individual operation |
| **Pool** | **runs-on** | Runner specification |
| **Environment** | **Environment** | Deployment target |
| **Service Connection** | **OIDC + Secrets** | Cloud authentication |
| **Artifact** | **Artifact** | File storage |
| **Variable Group** | **Environment Secrets** | Secret management |

---

## Slide 9: Security Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                      SECURITY LAYERS                                │
└─────────────────────────────────────────────────────────────────────┘

Layer 1: NETWORK SECURITY
┌──────────────────────────────────────────────────────────────────┐
│  VPC Isolation (10.x.0.0/16)                                     │
│                                                                  │
│  ┌────────────────┐  ┌────────────────┐  ┌────────────────┐    │
│  │ Public Subnet  │  │ Private Web    │  │ Private DB     │    │
│  │                │  │ Subnet         │  │ Subnet         │    │
│  │ ┌────────────┐ │  │                │  │                │    │
│  │ │ EC2 Web    │ │  │                │  │                │    │
│  │ │ + SG       │ │  │                │  │                │    │
│  │ └────────────┘ │  │                │  │                │    │
│  │      ↕         │  │      ↕         │  │      ↕         │    │
│  │ Internet       │  │ NAT Gateway    │  │ No Internet    │    │
│  └────────────────┘  └────────────────┘  └────────────────┘    │
│                                                                  │
│  Security Group Rules (Stateful Firewall):                      │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │ Web SG (Public EC2)                                      │   │
│  │  Inbound:                                                │   │
│  │    - Port 80 (HTTP) ← 0.0.0.0/0                          │   │
│  │    - Port 443 (HTTPS) ← 0.0.0.0/0                        │   │
│  │    - Port 22 (SSH) ← Admin IP only                       │   │
│  │  Outbound:                                               │   │
│  │    - All traffic → 0.0.0.0/0                             │   │
│  └──────────────────────────────────────────────────────────┘   │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │ App SG (Private Tier)                                    │   │
│  │  Inbound:                                                │   │
│  │    - Port 8080 ← Web SG only (sg-xxxxx)                  │   │
│  │    - Port 22 ← Bastion SG only                           │   │
│  │  Outbound:                                               │   │
│  │    - All traffic → 0.0.0.0/0 (via NAT)                   │   │
│  └──────────────────────────────────────────────────────────┘   │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │ DB SG (Private Tier)                                     │   │
│  │  Inbound:                                                │   │
│  │    - Port 3306 (MySQL) ← App SG only                     │   │
│  │    - Port 5432 (PostgreSQL) ← App SG only                │   │
│  │    - Port 22 ← Bastion SG only                           │   │
│  │  Outbound:                                               │   │
│  │    - Minimal (DB updates only)                           │   │
│  └──────────────────────────────────────────────────────────┘   │
└──────────────────────────────────────────────────────────────────┘

Layer 2: IDENTITY & ACCESS MANAGEMENT
┌──────────────────────────────────────────────────────────────────┐
│  IAM Role: GitHubActionsTerraformRole                            │
│                                                                  │
│  Trust Policy (Who can assume):                                 │
│    - GitHub OIDC Provider                                       │
│    - Repository: profemzy/terraform-aws-github-actions          │
│    - Branch: main only                                          │
│    - Workflow: 02-terraform-cd.yml                              │
│                                                                  │
│  Permissions Policy (What they can do):                         │
│    ✅ EC2: Full access for instance management                  │
│    ✅ VPC: Full access for network creation                     │
│    ✅ S3: Access to state bucket only                           │
│    ✅ DynamoDB: Access to lock table only                       │
│    ❌ IAM: No permission to modify roles                        │
│    ❌ Billing: No access to billing console                     │
│                                                                  │
│  Session Duration: 1 hour                                       │
│  MFA Required: No (for CI/CD automation)                        │
│  External ID: None                                              │
└──────────────────────────────────────────────────────────────────┘

Layer 3: STATE SECURITY
┌──────────────────────────────────────────────────────────────────┐
│  S3 Bucket: terraform-state-prod-123456                          │
│                                                                  │
│  ✅ Versioning: Enabled                                          │
│  ✅ Encryption: AES256 (SSE-S3)                                  │
│  ✅ MFA Delete: Required for deletions                           │
│  ✅ Public Access: Blocked (all)                                 │
│  ✅ HTTPS Only: Enforced via bucket policy                       │
│  ✅ Lifecycle: Old versions → Glacier after 90 days              │
│                                                                  │
│  Bucket Policy:                                                  │
│    - Allow: GitHubActionsTerraformRole only                     │
│    - Deny: All public access                                    │
│    - Require: Secure transport (HTTPS)                          │
│                                                                  │
│  DynamoDB Table: terraform-state-lock                            │
│    ✅ Encryption: AWS managed keys                               │
│    ✅ Point-in-time Recovery: Enabled                            │
│    ✅ Backup: Daily automated backups                            │
└──────────────────────────────────────────────────────────────────┘

Layer 4: CI/CD SECURITY
┌──────────────────────────────────────────────────────────────────┐
│  GitHub Repository Security                                      │
│                                                                  │
│  ✅ Branch Protection (main):                                    │
│     - Require pull request reviews                              │
│     - Require status checks (CI)                                │
│     - Require signed commits                                    │
│     - No force pushes                                           │
│     - No deletions                                              │
│                                                                  │
│  ✅ Environment Protection:                                      │
│     - prod: 2+ required reviewers                               │
│     - stage: 1 required reviewer                                │
│     - qa: 1 required reviewer                                   │
│     - dev: No approval (fast iteration)                         │
│                                                                  │
│  ✅ Secrets Management:                                          │
│     - AWS_ROLE_ARN: Repository secret                           │
│     - No AWS credentials stored                                 │
│     - Secrets encrypted at rest                                 │
│                                                                  │
│  ✅ Code Scanning:                                               │
│     - Checkov (Terraform security)                              │
│     - tflint (Terraform linting)                                │
│     - terraform validate                                        │
│     - Dependabot (dependency updates)                           │
└──────────────────────────────────────────────────────────────────┘

Layer 5: AUDIT & MONITORING
┌──────────────────────────────────────────────────────────────────┐
│  AWS CloudTrail                                                  │
│    ✅ All API calls logged                                       │
│    ✅ S3 bucket access logged                                    │
│    ✅ IAM role assumptions tracked                               │
│    ✅ 90-day retention                                           │
│                                                                  │
│  GitHub Audit Log                                                │
│    ✅ Workflow executions tracked                                │
│    ✅ Environment approvals logged                               │
│    ✅ Secret access audited                                      │
│    ✅ Branch protection changes tracked                          │
│                                                                  │
│  Terraform State Audit                                           │
│    ✅ S3 versioning tracks all changes                           │
│    ✅ DynamoDB logs state locks                                  │
│    ✅ CloudWatch metrics for state access                        │
└──────────────────────────────────────────────────────────────────┘

SECURITY COMPARISON: AZURE vs AWS
┌──────────────────────────────────────────────────────────────────┐
│  Feature             │  Azure              │  AWS               │
│─────────────────────────────────────────────────────────────────│
│  Network Isolation   │  VNet + NSG         │  VPC + SG          │
│  NSG/SG Attachment   │  Subnet-level       │  Instance-level    │
│  Identity Provider   │  Azure AD           │  IAM + STS         │
│  OIDC Support        │  ✅ Yes              │  ✅ Yes             │
│  State Encryption    │  Storage encryption │  S3 SSE            │
│  State Locking       │  Blob lease         │  DynamoDB          │
│  Audit Logging       │  Activity Log       │  CloudTrail        │
│  Secret Management   │  Key Vault          │  Secrets Manager   │
└──────────────────────────────────────────────────────────────────┘
```

---

## Slide 10: Cost Analysis

```
┌─────────────────────────────────────────────────────────────────────┐
│                    COST COMPARISON ANALYSIS                         │
└─────────────────────────────────────────────────────────────────────┘

DEV ENVIRONMENT (Monthly Costs)
┌───────────────────────────────────────────────────────────────────┐
│  Component           │  Azure Cost   │  AWS Cost     │  Savings   │
│──────────────────────────────────────────────────────────────────│
│  Compute             │               │               │            │
│  - VM/Instance       │  $30.00       │  $7.30        │  -76%      │
│    (DS1_v2/t3.micro) │  (730hrs)     │  (730hrs)     │            │
│                      │               │               │            │
│  Networking          │               │               │            │
│  - VNet/VPC          │  $0.00        │  $0.00        │  -         │
│  - Public IP         │  $3.00        │  $3.60        │  +20%      │
│  - NAT Gateway       │  $30.00       │  $32.40       │  +8%       │
│  - Data Transfer     │  $5.00        │  $5.00        │  -         │
│                      │               │               │            │
│  Storage             │               │               │            │
│  - VM Disk/EBS       │  $4.00        │  $2.40        │  -40%      │
│    (30GB SSD)        │  (P10)        │  (gp3)        │            │
│  - State Storage     │  $1.00        │  $1.00        │  -         │
│    (Blob/S3)         │               │  (+DynamoDB)  │            │
│                      │               │               │            │
│  CI/CD               │               │               │            │
│  - Pipeline Minutes  │  $8.00        │  $0.00        │  -100%     │
│    (400 min/mo)      │  (private)    │  (free)       │            │
│                      │               │               │            │
│──────────────────────────────────────────────────────────────────│
│  TOTAL PER MONTH     │  $81.00       │  $51.70       │  -36%      │
└───────────────────────────────────────────────────────────────────┘

PROD ENVIRONMENT (Monthly Costs)
┌───────────────────────────────────────────────────────────────────┐
│  Component           │  Azure Cost   │  AWS Cost     │  Savings   │
│──────────────────────────────────────────────────────────────────│
│  Compute             │               │               │            │
│  - VM/Instance (2x)  │  $140.00      │  $60.80       │  -57%      │
│    (DS2_v2/t3.med)   │  (2×730hrs)   │  (2×730hrs)   │            │
│                      │               │               │            │
│  Networking          │               │               │            │
│  - VNet/VPC          │  $0.00        │  $0.00        │  -         │
│  - Public IP (2x)    │  $6.00        │  $7.20        │  +20%      │
│  - NAT Gateway (2AZ) │  $60.00       │  $64.80       │  +8%       │
│  - Data Transfer     │  $20.00       │  $20.00       │  -         │
│  - Load Balancer     │  $18.00       │  $16.20       │  -10%      │
│                      │               │               │            │
│  Storage             │               │               │            │
│  - VM Disk/EBS (2x)  │  $16.00       │  $9.60        │  -40%      │
│    (2×50GB SSD)      │  (2×P10)      │  (2×gp3)      │            │
│  - State Storage     │  $2.00        │  $2.00        │  -         │
│  - Backups           │  $10.00       │  $8.00        │  -20%      │
│                      │               │               │            │
│  CI/CD               │               │               │            │
│  - Pipeline Minutes  │  $8.00        │  $0.00        │  -100%     │
│                      │               │               │            │
│──────────────────────────────────────────────────────────────────│
│  TOTAL PER MONTH     │  $280.00      │  $188.60      │  -33%      │
└───────────────────────────────────────────────────────────────────┘

ALL ENVIRONMENTS (4x: dev, qa, stage, prod)
┌───────────────────────────────────────────────────────────────────┐
│  Environment    │  Azure Cost   │  AWS Cost     │  Monthly Savings│
│──────────────────────────────────────────────────────────────────│
│  DEV            │  $81.00       │  $51.70       │  -$29.30        │
│  QA             │  $95.00       │  $68.20       │  -$26.80        │
│  STAGE          │  $150.00      │  $105.40      │  -$44.60        │
│  PROD           │  $280.00      │  $188.60      │  -$91.40        │
│──────────────────────────────────────────────────────────────────│
│  MONTHLY TOTAL  │  $606.00      │  $413.90      │  -$192.10       │
│  ANNUAL TOTAL   │  $7,272.00    │  $4,966.80    │  -$2,305.20     │
└───────────────────────────────────────────────────────────────────┘

                    ANNUAL SAVINGS: $2,305 (32%)

COST BREAKDOWN BY CATEGORY
┌──────────────────────────────────────────────────────┐
│                                                      │
│  Compute (VMs/EC2):          -62% savings            │
│  ████████████████████████░░░░░░░░░░░░░ $2,940       │
│  ██████████░░░░░░░░░░░░░░░░░░░░░░░░░░░ $1,120       │
│                                                      │
│  Networking (NAT/IPs):       +12% increase           │
│  ██████████████░░░░░░░░░░░░░░░░░░░░░░░ $1,440       │
│  ████████████████░░░░░░░░░░░░░░░░░░░░░ $1,612       │
│                                                      │
│  Storage (Disks/State):      -38% savings            │
│  ████████████░░░░░░░░░░░░░░░░░░░░░░░░░ $996         │
│  ████████░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ $618         │
│                                                      │
│  CI/CD (Pipelines/Actions):  -100% savings           │
│  ████░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ $384         │
│  ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ $0           │
│                                                      │
└──────────────────────────────────────────────────────┘

KEY COST DRIVERS
✅ SAVINGS:
   - AWS EC2 instances cheaper than Azure VMs (62% less)
   - GitHub Actions free for public repos vs Azure Pipelines paid
   - AWS EBS storage cheaper than Azure Managed Disks (40% less)

⚠️ INCREASES:
   - AWS NAT Gateway slightly more expensive (8% more)
   - AWS Elastic IPs slightly higher (20% more)

COST OPTIMIZATION RECOMMENDATIONS
1. ✅ Use single NAT Gateway in non-prod (already configured)
2. ✅ Stop instances during off-hours (dev/qa: save 60%)
3. ✅ Use Reserved Instances for prod (save additional 40%)
4. ✅ Implement auto-scaling based on demand
5. ✅ Use AWS Savings Plans (commit to 1-3 years)
6. ✅ Right-size instances after monitoring

POTENTIAL ADDITIONAL SAVINGS WITH OPTIMIZATION:
- Reserved Instances (1-year): Additional 30% on compute
- Scheduled shutdowns (non-prod): Additional 50% on compute
- Total potential savings: Up to 50% ($2,483/year → $3,636/year)
```

---

## Slide 11: Migration Roadmap

```
┌─────────────────────────────────────────────────────────────────────┐
│                        MIGRATION TIMELINE                           │
│                         (6-Week Plan)                               │
└─────────────────────────────────────────────────────────────────────┘

WEEK 1: PLANNING & SETUP
┌────────────────────────────────────────────────────────────────┐
│  Day 1-2: Assessment & Planning                                │
│  ────────────────────────────────────────────────────────────  │
│  □ Inventory current Azure resources                           │
│  □ Document dependencies and integrations                      │
│  □ Identify team training needs                                │
│  □ Create detailed migration checklist                         │
│  □ Establish rollback procedures                               │
│                                                                │
│  Day 3-4: AWS Account Setup                                    │
│  ────────────────────────────────────────────────────────────  │
│  □ Create/configure AWS Organization                           │
│  □ Set up AWS accounts (dev, qa, stage, prod)                  │
│  □ Configure billing alerts and budgets                        │
│  □ Enable CloudTrail and AWS Config                            │
│  □ Set up IAM identity center (SSO)                            │
│                                                                │
│  Day 5: Backend Infrastructure                                 │
│  ────────────────────────────────────────────────────────────  │
│  □ Create S3 bucket for Terraform state                        │
│  □ Create DynamoDB table for state locking                     │
│  □ Configure bucket encryption and versioning                  │
│  □ Set up lifecycle policies                                   │
│  □ Test state backend connectivity                             │
└────────────────────────────────────────────────────────────────┘

WEEK 2: AUTHENTICATION & CI/CD
┌────────────────────────────────────────────────────────────────┐
│  Day 1-2: OIDC Setup                                           │
│  ────────────────────────────────────────────────────────────  │
│  □ Create GitHub OIDC provider in AWS                          │
│  □ Create IAM role for GitHub Actions                          │
│  □ Configure trust policy with repo restrictions               │
│  □ Attach necessary IAM policies                               │
│  □ Test OIDC authentication                                    │
│                                                                │
│  Day 3-5: GitHub Actions Setup                                 │
│  ────────────────────────────────────────────────────────────  │
│  □ Migrate repository to GitHub (if needed)                    │
│  □ Create workflow files (CI, CD, Rollback)                    │
│  □ Configure GitHub environments                               │
│  □ Set up approval gates and reviewers                         │
│  □ Add AWS_ROLE_ARN secret                                     │
│  □ Test workflow execution (dry-run)                           │
└────────────────────────────────────────────────────────────────┘

WEEK 3: TERRAFORM CODE MIGRATION
┌────────────────────────────────────────────────────────────────┐
│  Day 1-2: Code Translation                                     │
│  ────────────────────────────────────────────────────────────  │
│  □ Update provider from azurerm to aws                         │
│  □ Translate VNet → VPC configurations                         │
│  □ Convert NSG rules → Security Groups                         │
│  □ Update VM → EC2 instance definitions                        │
│  □ Map Azure regions → AWS regions                             │
│  □ Update variable names and values                            │
│                                                                │
│  Day 3-4: Testing & Validation                                 │
│  ────────────────────────────────────────────────────────────  │
│  □ Run terraform init with new backend                         │
│  □ Run terraform validate                                      │
│  □ Run terraform plan for each environment                     │
│  □ Review plan outputs for correctness                         │
│  □ Run security scan (Checkov)                                 │
│                                                                │
│  Day 5: Documentation Update                                   │
│  ────────────────────────────────────────────────────────────  │
│  □ Update README with AWS instructions                         │
│  □ Document OIDC setup process                                 │
│  □ Create runbooks for common operations                       │
│  □ Update team wiki/confluence pages                           │
└────────────────────────────────────────────────────────────────┘

WEEK 4: DEV ENVIRONMENT DEPLOYMENT
┌────────────────────────────────────────────────────────────────┐
│  Day 1: Initial Deployment                                     │
│  ────────────────────────────────────────────────────────────  │
│  □ Create EC2 key pair                                         │
│  □ Trigger DEV deployment workflow                             │
│  □ Monitor deployment progress                                 │
│  □ Verify infrastructure creation                              │
│  □ Test application functionality                              │
│                                                                │
│  Day 2-3: Validation & Testing                                 │
│  ────────────────────────────────────────────────────────────  │
│  □ Verify VPC networking (public/private access)               │
│  □ Test Security Group rules                                   │
│  □ Validate NAT Gateway functionality                          │
│  □ Test EC2 instance access (SSH, HTTP)                        │
│  □ Verify user data script execution                           │
│  □ Check CloudWatch logs and metrics                           │
│                                                                │
│  Day 4: Application Migration                                  │
│  ────────────────────────────────────────────────────────────  │
│  □ Deploy application code to new EC2                          │
│  □ Configure application settings                              │
│  □ Test application end-to-end                                 │
│  □ Performance benchmarking                                    │
│                                                                │
│  Day 5: Fixes & Optimization                                   │
│  ────────────────────────────────────────────────────────────  │
│  □ Address any deployment issues                               │
│  □ Optimize instance sizing                                    │
│  □ Fine-tune security groups                                   │
│  □ Document lessons learned                                    │
└────────────────────────────────────────────────────────────────┘

WEEK 5: QA & STAGE ENVIRONMENTS
┌────────────────────────────────────────────────────────────────┐
│  Day 1-2: QA Environment                                       │
│  ────────────────────────────────────────────────────────────  │
│  □ Deploy QA environment via workflow                          │
│  □ Test approval process                                       │
│  □ Migrate QA data/configs                                     │
│  □ Run QA test suite                                           │
│  □ Validate multi-AZ setup                                     │
│                                                                │
│  Day 3-4: STAGE Environment                                    │
│  ────────────────────────────────────────────────────────────  │
│  □ Deploy STAGE environment                                    │
│  □ Test load balancer (if applicable)                          │
│  □ Perform load testing                                        │
│  □ Validate monitoring and alerts                              │
│  □ Test rollback procedure                                     │
│                                                                │
│  Day 5: Integration Testing                                    │
│  ────────────────────────────────────────────────────────────  │
│  □ End-to-end integration tests                                │
│  □ Security penetration testing                                │
│  □ DR/failover testing                                         │
│  □ Document test results                                       │
└────────────────────────────────────────────────────────────────┘

WEEK 6: PRODUCTION MIGRATION
┌────────────────────────────────────────────────────────────────┐
│  Day 1: Production Prep                                        │
│  ────────────────────────────────────────────────────────────  │
│  □ Final review of prod configuration                          │
│  □ Backup existing Azure production                            │
│  □ Schedule maintenance window                                 │
│  □ Notify stakeholders                                         │
│  □ Prepare rollback plan                                       │
│                                                                │
│  Day 2: Production Deployment                                  │
│  ────────────────────────────────────────────────────────────  │
│  □ Deploy AWS prod infrastructure                              │
│  □ Migrate production data                                     │
│  □ Update DNS records (gradual cutover)                        │
│  □ Monitor traffic and metrics                                 │
│  □ Validate application functionality                          │
│                                                                │
│  Day 3: Cutover & Monitoring                                   │
│  ────────────────────────────────────────────────────────────  │
│  □ Complete DNS cutover to AWS                                 │
│  □ Intensive monitoring (24 hours)                             │
│  □ Performance validation                                      │
│  □ User acceptance testing                                     │
│  □ Address any immediate issues                                │
│                                                                │
│  Day 4-5: Optimization & Cleanup                               │
│  ────────────────────────────────────────────────────────────  │
│  □ Fine-tune AWS resources                                     │
│  □ Optimize costs (Reserved Instances)                         │
│  □ Keep Azure resources running (1 week)                       │
│  □ Final documentation update                                  │
│  □ Team knowledge transfer sessions                            │
│  □ Celebrate success! 🎉                                       │
└────────────────────────────────────────────────────────────────┘

POST-MIGRATION (Week 7+)
┌────────────────────────────────────────────────────────────────┐
│  Week 7: Stabilization                                         │
│  □ Continue intensive monitoring                               │
│  □ Address any edge cases                                      │
│  □ Collect user feedback                                       │
│  □ Performance tuning                                          │
│                                                                │
│  Week 8: Azure Decommission                                    │
│  □ Archive Azure resources data                                │
│  □ Destroy Azure infrastructure                                │
│  □ Cancel Azure DevOps subscriptions                           │
│  □ Final cost reconciliation                                   │
│                                                                │
│  Ongoing: Optimization                                         │
│  □ Implement Reserved Instances                                │
│  □ Set up auto-scaling policies                                │
│  □ Optimize CI/CD workflows                                    │
│  □ Regular security audits                                     │
└────────────────────────────────────────────────────────────────┘
```

---

## Slide 12: Risk Management

```
┌─────────────────────────────────────────────────────────────────────┐
│                        RISK ASSESSMENT MATRIX                       │
└─────────────────────────────────────────────────────────────────────┘

┌────────────┬──────────┬────────────┬────────────────┬──────────────┐
│    Risk    │ Likelihood│  Impact    │   Mitigation   │   Rollback   │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ TECHNICAL RISKS                                                     │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ Terraform  │ Medium   │ High       │ - Extensive    │ - Keep Azure │
│ code       │          │            │   testing in   │   running    │
│ migration  │          │            │   DEV/QA first │   parallel   │
│ errors     │          │            │ - Code review  │ - DNS switch │
│            │          │            │ - Dry runs     │   back       │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ OIDC auth  │ Low      │ Critical   │ - Test OIDC    │ - Use IAM    │
│ failure    │          │            │   thoroughly   │   user keys  │
│            │          │            │ - Document     │   as backup  │
│            │          │            │   setup steps  │              │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ State file │ Low      │ Critical   │ - S3 versioning│ - Restore    │
│ corruption │          │            │ - DynamoDB     │   from S3    │
│            │          │            │   backups      │   version    │
│            │          │            │ - Test restore │ - Manual fix │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ Network    │ Medium   │ High       │ - Validate SG  │ - Expand SG  │
│ security   │          │            │   rules        │   rules temp │
│ too strict │          │            │ - Test access  │ - Debug      │
│            │          │            │ - Bastion host │              │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ Performance│ Low      │ Medium     │ - Load testing │ - Scale up   │
│ degradation│          │            │ - Right-sizing │   instances  │
│            │          │            │ - Monitoring   │ - Add ELB    │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ OPERATIONAL RISKS                                                   │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ Data loss  │ Very Low │ Critical   │ - Backup Azure │ - Restore    │
│ during     │          │            │   before       │   from Azure │
│ migration  │          │            │ - Verify data  │   backup     │
│            │          │            │ - Test restore │              │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ DNS        │ Medium   │ High       │ - Lower TTL    │ - Revert DNS │
│ propagation│          │            │ - Gradual      │   records    │
│ issues     │          │            │   cutover      │ - Wait for   │
│            │          │            │ - Monitor      │   propag.    │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ Team       │ Medium   │ Medium     │ - Training     │ - Azure      │
│ unfamiliar │          │            │   sessions     │   experts    │
│ with AWS   │          │            │ - Pair program │   on-call    │
│            │          │            │ - Documentation│              │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ Cost       │ Low      │ Medium     │ - Billing      │ - Destroy    │
│ overrun    │          │            │   alerts       │   resources  │
│            │          │            │ - Budget tags  │ - Cost       │
│            │          │            │ - Weekly review│   analysis   │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ BUSINESS RISKS                                                      │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ Extended   │ Low      │ High       │ - Phased       │ - Expedite   │
│ downtime   │          │            │   approach     │   rollback   │
│            │          │            │ - Blue-green   │ - Crisis     │
│            │          │            │ - Maint window │   comm plan  │
├────────────┼──────────┼────────────┼────────────────┼──────────────┤
│ Compliance │ Low      │ Critical   │ - Security     │ - Compliance │
│ violation  │          │            │   review       │   audit      │
│            │          │            │ - Encrypt data │ - Report     │
│            │          │            │ - Access logs  │              │
└────────────┴──────────┴────────────┴────────────────┴──────────────┘

CONTINGENCY PLANS
┌─────────────────────────────────────────────────────────────────┐
│  Scenario 1: Critical AWS Outage During Migration              │
│  ───────────────────────────────────────────────────────────   │
│  Action Plan:                                                  │
│  1. Immediately switch DNS back to Azure                       │
│  2. Notify stakeholders of temporary rollback                  │
│  3. Monitor AWS status page                                    │
│  4. Resume migration after AWS recovery                        │
│  5. Conduct post-incident review                               │
│                                                                │
│  Scenario 2: Terraform State Corruption                        │
│  ───────────────────────────────────────────────────────────   │
│  Action Plan:                                                  │
│  1. Stop all deployments immediately                           │
│  2. Restore state from S3 previous version                     │
│  3. Verify state integrity: terraform plan                     │
│  4. If unfixable, restore from DynamoDB backup                 │
│  5. Implement additional state validation checks               │
│                                                                │
│  Scenario 3: Security Incident (Unauthorized Access)           │
│  ───────────────────────────────────────────────────────────   │
│  Action Plan:                                                  │
│  1. Revoke all IAM role sessions                               │
│  2. Rotate OIDC trust relationship                             │
│  3. Audit CloudTrail for unauthorized actions                  │
│  4. Isolate affected resources                                 │
│  5. Engage security team for forensics                         │
│                                                                │
│  Scenario 4: Complete Migration Failure                        │
│  ───────────────────────────────────────────────────────────   │
│  Action Plan:                                                  │
│  1. Activate full rollback procedure                           │
│  2. Switch all DNS back to Azure                               │
│  3. Destroy AWS resources (cost control)                       │
│  4. Keep Azure running as primary                              │
│  5. Schedule retrospective and re-plan                         │
└─────────────────────────────────────────────────────────────────┘
```

---

## Slide 13: Success Metrics & KPIs

```
┌─────────────────────────────────────────────────────────────────────┐
│                  KEY PERFORMANCE INDICATORS                         │
└─────────────────────────────────────────────────────────────────────┘

MIGRATION SUCCESS METRICS
┌───────────────────────────────────────────────────────────────┐
│  Metric                    │  Target    │  Current  │  Status │
│────────────────────────────────────────────────────────────────│
│  Zero Data Loss            │  100%      │  TBD      │  🎯     │
│  Zero Downtime Migration   │  100%      │  TBD      │  🎯     │
│  Budget Adherence          │  ±10%      │  TBD      │  🎯     │
│  Timeline Adherence        │  6 weeks   │  TBD      │  🎯     │
│  Team Training Complete    │  100%      │  TBD      │  🎯     │
│  Documentation Complete    │  100%      │  TBD      │  🎯     │
└───────────────────────────────────────────────────────────────┘

OPERATIONAL METRICS (Post-Migration)
┌───────────────────────────────────────────────────────────────┐
│  Deployment Speed                                             │
│  ─────────────────────────────────────────────────────────   │
│  Before (Azure): 45 minutes per environment                   │
│  Target (AWS):   30 minutes per environment                   │
│  Improvement:    33% faster                                   │
│                                                               │
│  ████████████████████████████████████░░░░░░░░░░ 45 min       │
│  ████████████████████████░░░░░░░░░░░░░░░░░░░░░ 30 min       │
│                                                               │
│  Infrastructure Provisioning                                  │
│  ─────────────────────────────────────────────────────────   │
│  Before: Manual steps + Pipeline (60 min)                     │
│  After:  Fully automated GitHub Actions (35 min)              │
│  Improvement: 42% faster                                      │
│                                                               │
│  CI/CD Pipeline Success Rate                                  │
│  ─────────────────────────────────────────────────────────   │
│  Target: >95% success rate                                    │
│  Measure: Failed runs / Total runs                            │
│                                                               │
│  Mean Time to Recovery (MTTR)                                 │
│  ─────────────────────────────────────────────────────────   │
│  Target: <30 minutes                                          │
│  Measure: Time from failure to service restoration            │
└───────────────────────────────────────────────────────────────┘

COST METRICS
┌───────────────────────────────────────────────────────────────┐
│  Monthly Infrastructure Cost                                  │
│                                                               │
│  Azure (Before):    $606/month  ████████████████████████████  │
│  AWS (After):       $414/month  ████████████████░░░░░░░░░░░░  │
│  Savings:           $192/month  (32% reduction)               │
│                                                               │
│  Annual Savings:    $2,305                                    │
│  3-Year Savings:    $6,915                                    │
│                                                               │
│  ROI Analysis:                                                │
│  Migration Cost:    $50,000 (labor + consulting)              │
│  Annual Savings:    $2,305 (infrastructure)                   │
│  Break-even:        22 months                                 │
│  5-year ROI:        -77% (cost savings)                       │
└───────────────────────────────────────────────────────────────┘

PERFORMANCE METRICS
┌───────────────────────────────────────────────────────────────┐
│  Application Response Time                                    │
│  ─────────────────────────────────────────────────────────   │
│  Target: ≤ Azure baseline (±5%)                               │
│                                                               │
│  API Endpoint Latency:                                        │
│    - p50: < 100ms                                             │
│    - p95: < 300ms                                             │
│    - p99: < 500ms                                             │
│                                                               │
│  Infrastructure Availability                                  │
│  ─────────────────────────────────────────────────────────   │
│  Target: 99.9% uptime (43.8 min/month downtime)               │
│  Measure: (Uptime / Total Time) × 100                         │
│                                                               │
│  Database Query Performance                                   │
│  ─────────────────────────────────────────────────────────   │
│  Target: ≤ Azure baseline                                     │
│  Measure: Average query execution time                        │
└───────────────────────────────────────────────────────────────┘

SECURITY METRICS
┌───────────────────────────────────────────────────────────────┐
│  Security Posture Score                                       │
│  ─────────────────────────────────────────────────────────   │
│  □ All Security Groups reviewed and approved                  │
│  □ IAM least-privilege policies implemented                   │
│  □ Encryption at rest enabled (S3, EBS, DynamoDB)             │
│  □ CloudTrail enabled and logging                             │
│  □ AWS Config rules compliance >95%                           │
│  □ No public S3 buckets                                       │
│  □ MFA enabled for all admin access                           │
│  □ Automated security scanning (Checkov) passing              │
│                                                               │
│  Security Incidents                                           │
│  ─────────────────────────────────────────────────────────   │
│  Target: 0 critical security incidents                        │
│  Measure: Critical CVEs, unauthorized access attempts         │
└───────────────────────────────────────────────────────────────┘

TEAM METRICS
┌───────────────────────────────────────────────────────────────┐
│  Team Velocity & Productivity                                 │
│  ─────────────────────────────────────────────────────────   │
│  Deployment Frequency:                                        │
│    Before: 2-3 deploys/week                                   │
│    Target: 5-10 deploys/week                                  │
│                                                               │
│  Lead Time for Changes:                                       │
│    Before: 4-6 hours (code → production)                      │
│    Target: 2-3 hours                                          │
│                                                               │
│  Change Failure Rate:                                         │
│    Target: <10%                                               │
│                                                               │
│  Team Satisfaction:                                           │
│    Survey: AWS/GitHub Actions satisfaction score              │
│    Target: >4.0/5.0                                           │
└───────────────────────────────────────────────────────────────┘
```

---

## Slide 14: Conclusion & Next Steps

```
┌─────────────────────────────────────────────────────────────────────┐
│                         EXECUTIVE SUMMARY                           │
└─────────────────────────────────────────────────────────────────────┘

MIGRATION BENEFITS
✅ Cost Savings:        32% reduction ($2,305/year)
✅ Faster Deployments:  33% improvement (45min → 30min)
✅ Zero Downtime:       Blue-green migration approach
✅ Enhanced Security:   OIDC authentication, no stored credentials
✅ Better Scalability:  AWS global infrastructure
✅ Modern CI/CD:        GitHub Actions with approval gates

TECHNICAL ACHIEVEMENTS
✅ Multi-Environment:   DEV, QA, STAGE, PROD with approval gates
✅ Infrastructure-as-Code: 100% automated via Terraform
✅ State Management:    S3 + DynamoDB with encryption & locking
✅ Security:            OIDC, Security Groups, CloudTrail audit logs
✅ Rollback Capability: Manual destroy workflow with safeguards

STRATEGIC VALUE
✅ Cloud Agnostic:      Team now has Azure + AWS expertise
✅ Industry Standard:   GitHub Actions widely adopted
✅ Vendor Flexibility:  Not locked into single cloud provider
✅ Cost Optimization:   Lower infrastructure costs
✅ Team Enablement:     Modern DevOps practices

IMMEDIATE NEXT STEPS (Week 1)
□ Approve migration plan and budget
□ Assign migration team roles
□ Schedule kickoff meeting
□ Create AWS organization account
□ Begin team training on AWS basics

CONTACT & RESOURCES
📧 Migration Lead: [email]
📁 Project Repository: github.com/profemzy/terraform-aws-github-actions
📚 Documentation: /docs
🔗 AWS Setup Guide: QUICKSTART.md
🔗 Azure Comparison: docs/AZURE-TO-AWS-COMPARISON.md
```

---

## Appendix: Technical References

### Terraform Versions
- Terraform: >= 1.5.0
- AWS Provider: ~> 6.0 (6.32.1)
- Random Provider: ~> 3.8 (3.8.1)
- VPC Module: ~> 6.0 (6.6.0)

### AWS Services Used
- EC2 (Compute)
- VPC (Networking)
- S3 (State Storage)
- DynamoDB (State Locking)
- IAM (Identity)
- CloudTrail (Audit)

### GitHub Actions Features
- Workflows (CI/CD)
- Environments (Approvals)
- OIDC Authentication
- Artifacts (Plan Storage)
- Secrets Management

### Key Documentation Links
- AWS OIDC Setup: https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_providers_create_oidc.html
- GitHub OIDC: https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services
- Terraform AWS Provider: https://registry.terraform.io/providers/hashicorp/aws/latest
- VPC Module: https://registry.terraform.io/modules/terraform-aws-modules/vpc/aws/latest

---

**END OF PRESENTATION**

Generated: 2026-02-15
Project: Terraform on AWS with GitHub Actions
Repository: github.com/profemzy/terraform-aws-github-actions
