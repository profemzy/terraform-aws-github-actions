# SSH Keys Directory

## Important Notes

⚠️ **Security Warning**: The SSH keys in this directory are for **DEMO/TESTING purposes ONLY**.

### For Production Use:

1. **Generate your own key pair:**
   ```bash
   ssh-keygen -t rsa -b 4096 -f terraform-key -C "your-email@example.com"
   ```

2. **Import the public key to AWS:**
   ```bash
   aws ec2 import-key-pair \
     --key-name terraform-key \
     --public-key-material fileb://terraform-key.pub \
     --region us-west-2
   ```

3. **Never commit private keys to version control:**
   - Add `*.pem` and private keys to `.gitignore`
   - Use AWS Secrets Manager or Parameter Store for production

### Alternative: Use AWS Systems Manager Session Manager

For production environments, consider using AWS Systems Manager Session Manager instead of SSH:
- No need to manage SSH keys
- No need to open SSH ports
- Full audit trail of sessions
- Works with private instances (no public IP needed)

## Key Pair Name

The default key pair name in this project is: `terraform-key`

Update the `instance_keypair` variable in your `.tfvars` files if using a different name.
