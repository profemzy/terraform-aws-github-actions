# 🚀 Quick Start Guide

Get up and running with Terraform on AWS with GitHub Actions in under 30 minutes!

## Prerequisites Checklist

- [ ] AWS Account with admin access
- [ ] GitHub account
- [ ] GitHub repository (public or private)
- [ ] AWS CLI installed locally
- [ ] Git installed locally
- [ ] Terraform installed locally (for testing)

## 5-Minute Setup

### Step 1: Clone and Push to GitHub

```bash
# Initialize git (if not already done)
cd terraform-aws-github-actions
git init
git add .
git commit -m "Initial commit - AWS Terraform with GitHub Actions"

# Add your GitHub remote
git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO.git
git branch -M main
git push -u origin main
```

### Step 2: Create S3 Bucket for State

```bash
# Quick setup script
export BUCKET_NAME="tfstate-$(date +%s)"  # Unique name
export AWS_REGION="us-west-2"

aws s3api create-bucket \
  --bucket $BUCKET_NAME \
  --region $AWS_REGION \
  --create-bucket-configuration LocationConstraint=$AWS_REGION

aws s3api put-bucket-versioning \
  --bucket $BUCKET_NAME \
  --versioning-configuration Status=Enabled

aws dynamodb create-table \
  --table-name terraform-state-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST

echo "✅ Bucket created: $BUCKET_NAME"
echo "Update this in your workflow files!"
```

### Step 3: Setup AWS OIDC (One-time)

```bash
# Get your AWS account ID
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# Create OIDC provider
aws iam create-open-id-connect-provider \
  --url https://token.actions.githubusercontent.com \
  --client-id-list sts.amazonaws.com \
  --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1

# Create trust policy
cat > /tmp/trust-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Federated": "arn:aws:iam::${ACCOUNT_ID}:oidc-provider/token.actions.githubusercontent.com"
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
  }]
}
EOF

# Create IAM role
aws iam create-role \
  --role-name GitHubActionsTerraformRole \
  --assume-role-policy-document file:///tmp/trust-policy.json

# Attach admin policy (adjust for production!)
aws iam attach-role-policy \
  --role-name GitHubActionsTerraformRole \
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess

echo "✅ Role ARN: arn:aws:iam::${ACCOUNT_ID}:role/GitHubActionsTerraformRole"
echo "Add this to GitHub Secrets as AWS_ROLE_ARN"
```

### Step 4: Configure GitHub

1. **Add Secret:**
   - GitHub repo → Settings → Secrets and variables → Actions
   - New repository secret: `AWS_ROLE_ARN`
   - Value: `arn:aws:iam::YOUR_ACCOUNT:role/GitHubActionsTerraformRole`

2. **Update Workflows:**
   ```bash
   # Edit .github/workflows/02-terraform-cd.yml
   # Update line 15-16:
   S3_BUCKET: "your-bucket-name-from-step2"
   DYNAMODB_TABLE: "terraform-state-lock"

   # Same for 03-terraform-rollback.yml
   ```

3. **Create Environments:**
   - Settings → Environments → New environment
   - Create: `dev`, `qa`, `stage`, `prod`
   - For `qa`, `stage`, `prod`: Add required reviewers

### Step 5: Create EC2 Key Pair

```bash
# Generate key
ssh-keygen -t rsa -b 4096 -f terraform-key -N ""

# Import to AWS
aws ec2 import-key-pair \
  --key-name terraform-key \
  --public-key-material fileb://terraform-key.pub \
  --region us-west-2

echo "✅ Key pair created: terraform-key"
```

### Step 6: Deploy!

```bash
# Push to trigger deployment
git add .
git commit -m "Configure AWS backend"
git push origin main
```

Watch your GitHub Actions tab! 🎉

## What Happens Next?

1. ✅ **CI Workflow** runs (validates Terraform code)
2. ✅ **CD Workflow** triggers automatically
3. ✅ **DEV** deploys automatically (no approval)
4. ⏸️ **QA** waits for your approval
5. ⏸️ **STAGE** waits for your approval
6. ⏸️ **PROD** waits for your approval

## Accessing Your Infrastructure

After DEV deploys:

```bash
# Get the public IP from GitHub Actions workflow output
# Or from AWS Console → EC2 → Instances

# Visit in browser:
http://[EC2_PUBLIC_IP]

# SSH access:
ssh -i terraform-key ec2-user@[EC2_PUBLIC_IP]
```

## Common First-Time Issues

### "Error assuming role"
- ✅ Check: OIDC provider exists in IAM
- ✅ Check: Role trust policy has correct repo name
- ✅ Check: GitHub secret `AWS_ROLE_ARN` is set

### "Backend initialization failed"
- ✅ Check: S3 bucket name is correct in workflow
- ✅ Check: DynamoDB table exists
- ✅ Check: IAM role has S3 and DynamoDB permissions

### "Key pair not found"
- ✅ Check: Key imported to correct region (us-west-2)
- ✅ Check: Key name is "terraform-key"

## Cost Estimate

**DEV Environment (first month):**
- EC2 t3.micro: ~$7/mo
- Elastic IP: ~$3.60/mo
- NAT Gateway: ~$32/mo
- Data transfer: ~$5/mo
- **Total: ~$48/month**

**To reduce costs:**
- Set `vpc_single_nat_gateway = true` (already done!)
- Stop EC2 instances when not in use
- Use spot instances for non-prod

## Next Steps

Once deployed:

1. **Customize Infrastructure:**
   - Edit `terraform-manifests/*.tf` files
   - Adjust variables in `*.tfvars` files
   - Commit and push to deploy

2. **Add More Environments:**
   - Create `uat.tfvars`
   - Add jobs in CD workflow
   - Create GitHub environment

3. **Improve Security:**
   - Replace admin policy with least-privilege
   - Enable AWS CloudTrail
   - Add AWS Config rules
   - Use AWS Secrets Manager for SSH keys

4. **Add Monitoring:**
   - CloudWatch dashboards
   - SNS notifications
   - AWS Cost Anomaly Detection

## 🧹 Complete Cleanup Guide

**⚠️ IMPORTANT:** Follow this cleanup process to avoid unexpected AWS charges after completing the lab!

### Why Cleanup Matters
Running AWS resources incurs costs even when idle:
- NAT Gateway: ~$32/month (runs 24/7)
- EC2 instances: ~$7-60/month depending on type
- Elastic IPs (if unattached): ~$3.60/month
- S3 storage and DynamoDB requests: minimal but ongoing

**Estimated cost if left running: $40-200/month depending on environments deployed**

### Step-by-Step Cleanup Process

#### Option 1: Cleanup via GitHub Actions (Recommended)

**Destroy each environment separately:**

```bash
# 1. Destroy PROD (if deployed)
1. Go to: Actions → Terraform Rollback
2. Click: Run workflow
3. Select: prod
4. Type: DESTROY
5. Click: Run workflow
6. Approve when prompted
7. Wait for completion (~5-10 minutes)

# 2. Repeat for STAGE (if deployed)
# 3. Repeat for QA (if deployed)
# 4. Repeat for DEV

# Important: Destroy in reverse order (PROD → STAGE → QA → DEV)
```

#### Option 2: Cleanup via Local Terminal

**Destroy infrastructure for each environment:**

```bash
cd terraform-manifests

# Set your bucket name from Step 2 of setup
export BUCKET_NAME="your-bucket-name"

# Destroy DEV
terraform init \
  -backend-config="bucket=$BUCKET_NAME" \
  -backend-config="key=dev/terraform.tfstate" \
  -backend-config="region=us-west-2" \
  -backend-config="dynamodb_table=terraform-state-lock"

terraform destroy -var-file=dev.tfvars -auto-approve

# Repeat for QA
terraform init -reconfigure \
  -backend-config="bucket=$BUCKET_NAME" \
  -backend-config="key=qa/terraform.tfstate" \
  -backend-config="region=us-west-2" \
  -backend-config="dynamodb_table=terraform-state-lock"

terraform destroy -var-file=qa.tfvars -auto-approve

# Repeat for STAGE and PROD if deployed
```

#### Step 2: Delete AWS Setup Resources

**After destroying all environments, clean up the setup resources:**

```bash
# Get your account ID
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# 1. Delete EC2 Key Pair
aws ec2 delete-key-pair --key-name terraform-key --region us-west-2
rm -f terraform-key terraform-key.pub
echo "✅ EC2 key pair deleted"

# 2. Delete IAM Role
aws iam detach-role-policy \
  --role-name GitHubActionsTerraformRole \
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess

aws iam delete-role --role-name GitHubActionsTerraformRole
echo "✅ IAM role deleted"

# 3. Delete OIDC Provider
aws iam delete-open-id-connect-provider \
  --open-id-connect-provider-arn \
  "arn:aws:iam::${ACCOUNT_ID}:oidc-provider/token.actions.githubusercontent.com"
echo "✅ OIDC provider deleted"

# 4. Empty and Delete S3 Bucket
export BUCKET_NAME="your-bucket-name"  # Use your actual bucket name

# Empty the bucket first
aws s3 rm s3://$BUCKET_NAME --recursive

# Delete all versions (if versioning was enabled)
aws s3api delete-objects --bucket $BUCKET_NAME \
  --delete "$(aws s3api list-object-versions \
    --bucket $BUCKET_NAME \
    --query '{Objects: Versions[].{Key:Key,VersionId:VersionId}}' \
    --max-items 1000)"

# Delete the bucket
aws s3api delete-bucket --bucket $BUCKET_NAME --region us-west-2
echo "✅ S3 bucket deleted"

# 5. Delete DynamoDB Table
aws dynamodb delete-table --table-name terraform-state-lock --region us-west-2
echo "✅ DynamoDB table deleted"
```

#### Step 3: Verify Complete Cleanup

**Run these commands to verify everything is deleted:**

```bash
# Check for running EC2 instances
aws ec2 describe-instances \
  --filters "Name=tag:ManagedBy,Values=Terraform" \
  --query "Reservations[].Instances[?State.Name=='running'].InstanceId" \
  --region us-west-2

# Check for Elastic IPs
aws ec2 describe-addresses \
  --filters "Name=tag:ManagedBy,Values=Terraform" \
  --query "Addresses[].PublicIp" \
  --region us-west-2

# Check for VPCs (should only show default VPC)
aws ec2 describe-vpcs \
  --filters "Name=tag:ManagedBy,Values=Terraform" \
  --query "Vpcs[].VpcId" \
  --region us-west-2

# Check for NAT Gateways
aws ec2 describe-nat-gateways \
  --filter "Name=state,Values=available" \
  --query "NatGateways[?Tags[?Key=='ManagedBy' && Value=='Terraform']].NatGatewayId" \
  --region us-west-2

# If any resources are returned, they need manual deletion!
```

#### Step 4: Manual Cleanup (If Needed)

If any resources remain:

```bash
# Force delete NAT Gateways (these cost the most!)
aws ec2 delete-nat-gateway --nat-gateway-id nat-xxxxx --region us-west-2

# Terminate EC2 instances
aws ec2 terminate-instances --instance-ids i-xxxxx --region us-west-2

# Release Elastic IPs
aws ec2 release-address --allocation-id eipalloc-xxxxx --region us-west-2

# Delete VPC (last)
aws ec2 delete-vpc --vpc-id vpc-xxxxx --region us-west-2
```

#### Step 5: GitHub Repository Cleanup (Optional)

If you want to remove the GitHub repository:

```bash
# Via GitHub CLI (if installed)
gh repo delete profemzy/terraform-aws-github-actions --yes

# Or manually:
# 1. Go to GitHub.com
# 2. Repository → Settings
# 3. Scroll to bottom → Delete this repository
# 4. Type repository name to confirm
```

### Cleanup Verification Checklist

- [ ] All environments destroyed (dev, qa, stage, prod)
- [ ] EC2 instances terminated
- [ ] Elastic IPs released
- [ ] NAT Gateways deleted
- [ ] VPCs deleted (except default)
- [ ] S3 bucket emptied and deleted
- [ ] DynamoDB table deleted
- [ ] IAM role deleted
- [ ] OIDC provider deleted
- [ ] EC2 key pair deleted
- [ ] GitHub repository deleted (optional)

### Cost Monitoring

**Check your AWS billing dashboard:**
```bash
# View current month's costs
aws ce get-cost-and-usage \
  --time-period Start=$(date -u +%Y-%m-01),End=$(date -u +%Y-%m-%d) \
  --granularity MONTHLY \
  --metrics BlendedCost \
  --group-by Type=SERVICE

# Set up billing alert (recommended)
aws cloudwatch put-metric-alarm \
  --alarm-name billing-alert \
  --alarm-description "Alert when charges exceed $10" \
  --metric-name EstimatedCharges \
  --namespace AWS/Billing \
  --statistic Maximum \
  --period 21600 \
  --evaluation-periods 1 \
  --threshold 10 \
  --comparison-operator GreaterThanThreshold
```

### Common Cleanup Issues

**"Cannot delete VPC - has dependencies"**
```bash
# Delete in this order:
1. NAT Gateways (wait 5 mins for deletion)
2. EC2 Instances
3. Elastic IPs
4. Security Groups (except default)
5. Subnets
6. Internet Gateway
7. VPC
```

**"S3 bucket not empty"**
```bash
# Force delete all objects including versions
aws s3api delete-bucket --bucket $BUCKET_NAME --region us-west-2 --force
```

**"Resources still showing after deletion"**
- Wait 5-10 minutes for AWS eventual consistency
- Check other regions: `aws ec2 describe-regions --query "Regions[].RegionName"`
- Some resources (like Elastic IPs) may take up to 24 hours to fully deprovision

### Emergency Stop

**If you need to stop costs IMMEDIATELY:**

```bash
# Stop all EC2 instances (keeps data, stops compute charges)
aws ec2 stop-instances --instance-ids $(aws ec2 describe-instances \
  --filters "Name=tag:ManagedBy,Values=Terraform" "Name=instance-state-name,Values=running" \
  --query "Reservations[].Instances[].InstanceId" \
  --output text --region us-west-2) --region us-west-2

# Delete all NAT Gateways (biggest cost driver)
for nat in $(aws ec2 describe-nat-gateways --filter "Name=state,Values=available" \
  --query "NatGateways[].NatGatewayId" --output text --region us-west-2); do
  aws ec2 delete-nat-gateway --nat-gateway-id $nat --region us-west-2
done

echo "⚠️ Emergency stop complete. Run full cleanup when ready."
```

---

**💰 Remember:** AWS charges by the hour/minute for most services. Complete cleanup as soon as you're done with the lab to avoid unnecessary charges!

## Support

- 📖 [Full README](README.md)
- 🤖 [AI Agent Guide](AGENTS.md)
- 🔄 [Azure Comparison](docs/AZURE-TO-AWS-COMPARISON.md)
- 🐛 [GitHub Issues](https://github.com/YOUR_USERNAME/YOUR_REPO/issues)

---

**Ready to deploy?** Just push to `main` and watch the magic happen! ✨
