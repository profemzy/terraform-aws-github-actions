#!/bin/bash
# Web Server Initialization Script

# Update system packages
sudo yum update -y

# Install Apache Web Server
sudo yum install -y httpd

# Start and enable Apache
sudo systemctl start httpd
sudo systemctl enable httpd

# Create a simple web page
sudo cat <<EOF > /var/www/html/index.html
<!DOCTYPE html>
<html>
<head>
    <title>Terraform on AWS</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 50px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
        }
        .container {
            background: rgba(255,255,255,0.1);
            padding: 30px;
            border-radius: 10px;
            backdrop-filter: blur(10px);
        }
        h1 { color: #ffffff; }
        .info {
            background: rgba(0,0,0,0.2);
            padding: 15px;
            border-radius: 5px;
            margin: 10px 0;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 Terraform on AWS with GitHub Actions</h1>
        <div class="info">
            <p><strong>Server:</strong> $(hostname)</p>
            <p><strong>Environment:</strong> ${environment}</p>
            <p><strong>Instance ID:</strong> $(ec2-metadata --instance-id | cut -d ' ' -f 2)</p>
            <p><strong>Availability Zone:</strong> $(ec2-metadata --availability-zone | cut -d ' ' -f 2)</p>
            <p><strong>Region:</strong> $(ec2-metadata --availability-zone | cut -d ' ' -f 2 | sed 's/[a-z]$//')</p>
        </div>
        <p>✅ Infrastructure deployed successfully via Terraform!</p>
        <p>🔄 CI/CD powered by GitHub Actions</p>
    </div>
</body>
</html>
EOF

# Set proper permissions
sudo chmod 644 /var/www/html/index.html

echo "Web server initialization complete!"
