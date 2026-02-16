# Terraform on AWS with GitHub Actions

A complete Infrastructure-as-Code (IaC) solution using Terraform on AWS with GitHub Actions workflows. Features OIDC authentication, plan/apply separation with approvals, and automated rollback capabilities.

## 🏗️ Architecture Overview

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│     CI      │────▶│  DEV        │────▶│  QA         │────▶│  STAGE      │────▶│  PROD       │
│  (Validate) │     │ (Auto)      │     │ (Plan→App)  │     │ (Plan→App)  │     │ (Plan→App)  │
└─────────────┘     └─────────────┘     └─────────────┘     └─────────────┘     └─────────────┘
                           │                   │                   │                   │
                           ▼                   ▼                   ▼                   ▼
                    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
                    │ No Approval │    │  [APPROVE]  │    │  [APPROVE]  │    │  [APPROVE]  │
                    └─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
```

## 📊 Workflows

| Workflow | Purpose | Trigger |
|----------|---------|---------|
| **01-CI** | Validate & security scan Terraform code | Push/PR to `main` with `.tf` or `.tfvars` changes |
| **02-CD** | Deploy to DEV→QA→STAGE→PROD | Auto after CI success |
| **03-Rollback** | Destroy infrastructure | Manual only (workflow_dispatch) |

## ✨ Key Features

### 1. OIDC Authentication (No Secrets!)
- Uses GitHub OIDC to authenticate with AWS
- No long-lived AWS credentials stored in GitHub
- Federated identity with IAM roles
- Secure, temporary credentials

### 2. Plan → Approval → Apply Flow
- **DEV**: Plan + Apply automatically
- **QA/STAGE/PROD**: Plan runs first, waits for approval, then applies
- Review Terraform plan before applying changes
- Plans are saved as artifacts for audit trail

### 3. Multi-Environment Support

| Environment | Approval Required | VPC CIDR | Instance Type | Instance Count |
|-------------|-------------------|----------|---------------|----------------|
| `dev` | ❌ No | 10.1.0.0/16 | t3.micro | 1 |
| `qa` | ✅ Yes | 10.2.0.0/16 | t3.small | 1 |
| `stage` | ✅ Yes | 10.3.0.0/16 | t3.small | 2 |
| `prod` | ✅ Yes | 10.4.0.0/16 | t3.medium | 2 |

### 4. Rollback Workflow
- Manual trigger only (workflow_dispatch)
- Requires typing "DESTROY" to confirm
- 60-second countdown before destruction
- Environment approval gates (configurable)

## 🏛️ Infrastructure Components

### AWS Resources Provisioned

**Networking:**
- VPC with custom CIDR per environment
- Public Subnets (2 AZs)
- Private Subnets for Web Tier (2 AZs)
- Private Subnets for App Tier (2 AZs)
- Private Subnets for DB Tier (2 AZs)
- NAT Gateways for private subnet internet access
- Internet Gateway for public subnets

**Security:**
- Security Group for Web tier (HTTP, HTTPS, SSH)
- Security Group for App tier (port 8080, SSH from Web)
- Security Group for DB tier (MySQL 3306, PostgreSQL 5432 from App)
- Security Group for Bastion host (SSH)

**Compute:**
- EC2 instances with Amazon Linux 2023
- Elastic IPs for web instances
- User data script for Apache web server setup

## 📁 Project Structure

```
.
├── .github/
│   └── workflows/
│       ├── 01-terraform-ci.yml          # CI: Validate & Security Scan
│       ├── 02-terraform-cd.yml          # CD: Multi-env deployment
│       └── 03-terraform-rollback.yml    # Rollback: Infrastructure destroy
│
├── terraform-manifests/
│   ├── c1-versions.tf                   # Terraform & provider versions
│   ├── c2-generic-input-variables.tf    # Generic variables
│   ├── c3-locals.tf                     # Local values
│   ├── c4-random-resources.tf           # Random string generator
│   ├── c6-01-vpc-input-variables.tf     # VPC variables
│   ├── c6-02-vpc.tf                     # VPC module
│   ├── c6-03-web-security-group.tf      # Web tier SG
│   ├── c6-04-app-security-group.tf      # App tier SG
│   ├── c6-05-db-security-group.tf       # DB tier SG
│   ├── c6-06-bastion-security-group.tf  # Bastion SG
│   ├── c6-07-vpc-outputs.tf            # VPC outputs
│   ├── c7-01-ec2-input-variables.tf     # EC2 variables
│   ├── c7-02-ami-datasource.tf          # AMI data source
│   ├── c7-03-ec2-instance.tf            # EC2 instance resource
│   ├── c7-04-elastic-ip.tf              # Elastic IP
│   ├── c7-05-ec2-outputs.tf             # EC2 outputs
│   ├── terraform.tfvars                 # Global variables
│   ├── dev.tfvars                       # DEV environment values
│   ├── qa.tfvars                        # QA environment values
│   ├── stage.tfvars                     # STAGE environment values
│   ├── prod.tfvars                      # PROD environment values
│   │
│   ├── app-scripts/
│   │   └── web-init.sh                  # Web server initialization
│   │
│   └── ssh-keys/
│       └── README.md                    # SSH key setup instructions
│
├── docs/
│   └── (additional documentation)
│
├── README.md                            # This file
└── AGENTS.md                            # AI agent guide
```

## 🚀 Setup Instructions

### Prerequisites

- GitHub account with a repository
- AWS account with appropriate permissions
- Basic understanding of Terraform and GitHub Actions

### Step 1: Create S3 Bucket for Terraform State

```bash
# Set variables
export AWS_REGION="us-west-2"
export BUCKET_NAME="your-unique-terraform-state-bucket"
export DYNAMODB_TABLE="terraform-state-lock"

# Create S3 bucket
aws s3api create-bucket \
  --bucket $BUCKET_NAME \
  --region $AWS_REGION \
  --create-bucket-configuration LocationConstraint=$AWS_REGION

# Enable versioning
aws s3api put-bucket-versioning \
  --bucket $BUCKET_NAME \
  --versioning-configuration Status=Enabled

# Enable encryption
aws s3api put-bucket-encryption \
  --bucket $BUCKET_NAME \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      }
    }]
  }'

# Block public access
aws s3api put-public-access-block \
  --bucket $BUCKET_NAME \
  --public-access-block-configuration \
    BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

# Create DynamoDB table for state locking
aws dynamodb create-table \
  --table-name $DYNAMODB_TABLE \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region $AWS_REGION
```

### Step 2: Configure AWS OIDC for GitHub Actions

```bash
# Create the OIDC provider (run this once)
aws iam create-open-id-connect-provider \
  --url https://token.actions.githubusercontent.com \
  --client-id-list sts.amazonaws.com \
  --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1

# Create IAM role with trust policy (save as trust-policy.json)
cat > trust-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::YOUR_ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
        },
        "StringLike": {
          "token.actions.githubusercontent.com:sub": "repo:YOUR_GITHUB_ORG/YOUR_REPO:*"
        }
      }
    }
  ]
}
EOF

# Create the IAM role
aws iam create-role \
  --role-name GitHubActionsTerraformRole \
  --assume-role-policy-document file://trust-policy.json

# Attach policies (adjust as needed for your security requirements)
aws iam attach-role-policy \
  --role-name GitHubActionsTerraformRole \
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
```

### Step 3: Configure GitHub Repository

1. **Add AWS Role ARN as Secret:**
   - Go to your GitHub repository
   - Settings → Secrets and variables → Actions
   - Click "New repository secret"
   - Name: `AWS_ROLE_ARN`
   - Value: `arn:aws:iam::YOUR_ACCOUNT_ID:role/GitHubActionsTerraformRole`

2. **Update Workflow Files:**

   Edit `.github/workflows/02-terraform-cd.yml` and `.github/workflows/03-terraform-rollback.yml`:

   ```yaml
   env:
     S3_BUCKET: "your-unique-terraform-state-bucket"  # Your actual bucket name
     DYNAMODB_TABLE: "terraform-state-lock"           # Your actual table name
   ```

3. **Create GitHub Environments:**

   Go to Settings → Environments and create:
   - `dev` (no protection rules)
   - `qa-plan` (no protection rules)
   - `qa` (add required reviewers)
   - `stage-plan` (no protection rules)
   - `stage` (add required reviewers)
   - `prod-plan` (no protection rules)
   - `prod` (add required reviewers)
   - `dev-destroy` (optional: add reviewers)
   - `qa-destroy` (add required reviewers)
   - `stage-destroy` (add required reviewers)
   - `prod-destroy` (add required reviewers)

### Step 4: Create EC2 Key Pair

```bash
# Generate SSH key pair
ssh-keygen -t rsa -b 4096 -f terraform-key -C "terraform-aws"

# Import public key to AWS
aws ec2 import-key-pair \
  --key-name terraform-key \
  --public-key-material fileb://terraform-key.pub \
  --region us-west-2

# Move private key to safe location
mv terraform-key ~/.ssh/
chmod 400 ~/.ssh/terraform-key
```

### Step 5: Deploy!

1. **Push code to GitHub:**
   ```bash
   git add .
   git commit -m "Initial commit - Terraform AWS infrastructure"
   git push origin main
   ```

2. **Watch the workflows:**
   - CI workflow validates code
   - CD workflow deploys to DEV automatically
   - Approve deployments for QA, STAGE, and PROD

3. **Access your infrastructure:**
   - Check workflow outputs for EC2 public IPs
   - Visit `http://[EC2_PUBLIC_IP]` to see the web server

## 🔄 Usage

### Deploy Infrastructure

1. **Make changes** to Terraform files
2. **Commit and push** to `main` branch
3. **CI workflow** runs automatically (validates code)
4. **CD workflow** triggers after CI success:
   - DEV: Deploys automatically
   - QA/STAGE/PROD: Review plan → Approve → Apply

### Rollback/Destroy Infrastructure

1. Go to **Actions** → **Terraform Rollback**
2. Click **Run workflow**
3. Select:
   - **Environment**: dev/qa/stage/prod
   - **Confirm**: Type `DESTROY`
4. Click **Run workflow**
5. **Approve** in the environment (if configured)
6. **Wait** for 60-second countdown
7. Infrastructure is destroyed

## 🔐 Security Best Practices

1. ✅ **Use OIDC** - No long-lived credentials in GitHub
2. ✅ **Environment Approvals** - Require approval for production
3. ✅ **Separate Workflows** - CI, CD, and Rollback are isolated
4. ✅ **Manual Rollback** - Destruction requires explicit confirmation
5. ✅ **State Locking** - DynamoDB prevents concurrent modifications
6. ✅ **State Encryption** - S3 bucket encryption enabled
7. ✅ **Plan Review** - Always review plan before apply
8. ✅ **Security Scanning** - Checkov scans for misconfigurations

## 📊 Azure to AWS Comparison

| Component | Azure | AWS |
|-----------|-------|-----|
| **Virtual Network** | Azure Virtual Network (VNet) | Amazon VPC |
| **Subnets** | Azure Subnets | AWS Subnets |
| **Network Security** | Network Security Groups (NSG) | Security Groups |
| **Virtual Machine** | Azure VM | EC2 Instance |
| **Public IP** | Azure Public IP | Elastic IP (EIP) |
| **Load Balancer** | Azure Load Balancer | Application/Network Load Balancer |
| **State Storage** | Azure Storage Account | S3 Bucket + DynamoDB |
| **CI/CD** | Azure DevOps Pipelines | GitHub Actions |
| **Authentication** | Service Connection (OIDC) | IAM Role (OIDC) |
| **Region** | Location (e.g., westus) | Region (e.g., us-west-2) |
| **Availability** | Availability Zones | Availability Zones |

## 🐛 Troubleshooting

### "Error assuming role"
**Solution**: Verify that:
- OIDC provider is created in AWS
- IAM role trust policy includes your GitHub repo
- `AWS_ROLE_ARN` secret is correctly set

### "Backend configuration required"
**Solution**: Update `S3_BUCKET` and `DYNAMODB_TABLE` in workflow files

### "State lock timeout"
**Solution**: Check for stuck state locks in DynamoDB and manually release if needed

### "EC2 key pair not found"
**Solution**: Import your public key to AWS EC2 in the correct region

### "Plan artifact not found"
**Solution**: Ensure the plan step completed successfully and uploaded the artifact

## 📝 License

MIT License - See LICENSE file

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes
4. Test locally
5. Create Pull Request
6. CI will validate your changes

## 📞 Support

- Create an issue in GitHub
- Check workflow logs for errors
- Review Terraform plan output
- Verify AWS permissions

---

**🎉 Happy Infrastructure as Code with Terraform and GitHub Actions!**
