#!/bin/bash
################################################################################
# Flood Heroes - EC2 User Data Script
# This script automatically configures a new EC2 instance for the application
################################################################################

set -e  # Exit on error

# Log everything
exec > >(tee /var/log/user-data.log)
exec 2>&1

echo "=================================================="
echo "Flood Heroes EC2 Setup Started: $(date)"
echo "=================================================="

################################################################################
# CONFIGURATION VARIABLES
# These should be replaced with your actual values or passed via environment
################################################################################

DB_HOST="${DB_HOST:-flood-heroes-db.REPLACE-WITH-YOUR-RDS-ENDPOINT.rds.amazonaws.com}"
DB_PORT="${DB_PORT:-3306}"
DB_USER="${DB_USER:-admin}"
DB_PASSWORD="${DB_PASSWORD:-REPLACE-WITH-YOUR-PASSWORD}"
DB_DATABASE="${DB_DATABASE:-FloodHeroesDB}"
JWT_SECRET="${JWT_SECRET:-REPLACE-WITH-RANDOM-SECRET-KEY}"
NODE_ENV="${NODE_ENV:-production}"
APP_PORT="${APP_PORT:-3000}"

################################################################################
# SYSTEM UPDATES
################################################################################

echo "Step 1: Updating system packages..."
sudo yum update -y

################################################################################
# INSTALL NODE.JS
################################################################################

echo "Step 2: Installing Node.js 18.x..."
curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -
sudo yum install -y nodejs

# Verify installation
node --version
npm --version

################################################################################
# INSTALL ADDITIONAL TOOLS
################################################################################

echo "Step 3: Installing additional tools..."

# Git for version control
sudo yum install -y git

# MySQL client for database operations
sudo yum install -y mysql

# CloudWatch agent for monitoring
wget https://s3.amazonaws.com/amazoncloudwatch-agent/amazon_linux/amd64/latest/amazon-cloudwatch-agent.rpm
sudo rpm -U ./amazon-cloudwatch-agent.rpm
rm -f amazon-cloudwatch-agent.rpm

# Apache Bench for load testing (optional)
sudo yum install -y httpd-tools

################################################################################
# CREATE APPLICATION DIRECTORY
################################################################################

echo "Step 4: Creating application directory..."
sudo mkdir -p /var/www/flood-heroes
sudo chown -R ec2-user:ec2-user /var/www/flood-heroes
cd /var/www/flood-heroes

################################################################################
# DEPLOY APPLICATION
################################################################################

echo "Step 5: Deploying application..."

# Option A: Clone from Git (uncomment and modify if you have a GitHub repo)
# git clone https://github.com/YOUR_USERNAME/flood-heroes.git .

# Option B: Download from S3 (uncomment and modify if you uploaded to S3)
# aws s3 sync s3://your-bucket-name/flood-heroes/ /var/www/flood-heroes/

# Option C: The application will be uploaded manually via SCP
# For now, create a placeholder
echo "Application deployed at $(date)" > /var/www/flood-heroes/deployment.log

################################################################################
# CREATE ENVIRONMENT FILE
################################################################################

echo "Step 6: Creating environment configuration..."
cat > /var/www/flood-heroes/.env << EOF
# Server Configuration
NODE_ENV=${NODE_ENV}
PORT=${APP_PORT}

# Database Configuration
DB_HOST=${DB_HOST}
DB_PORT=${DB_PORT}
DB_USER=${DB_USER}
DB_PASSWORD=${DB_PASSWORD}
DB_DATABASE=${DB_DATABASE}

# JWT Configuration
JWT_SECRET=${JWT_SECRET}

# Application Settings
APP_NAME=Flood Heroes
APP_URL=http://localhost:${APP_PORT}

# Logging
LOG_LEVEL=info
EOF

# Secure the environment file
chmod 600 /var/www/flood-heroes/.env
chown ec2-user:ec2-user /var/www/flood-heroes/.env

################################################################################
# INSTALL NPM DEPENDENCIES
################################################################################

echo "Step 7: Installing npm dependencies..."
# This will only work if package.json exists
if [ -f "/var/www/flood-heroes/package.json" ]; then
    cd /var/www/flood-heroes
    npm install --production
else
    echo "package.json not found - dependencies will be installed manually"
fi

################################################################################
# CREATE SYSTEMD SERVICE
################################################################################

echo "Step 8: Creating systemd service..."
sudo tee /etc/systemd/system/flood-heroes.service > /dev/null << 'EOF'
[Unit]
Description=Flood Heroes Node.js Application
Documentation=https://github.com/your-repo/flood-heroes
After=network.target

[Service]
Type=simple
User=ec2-user
Group=ec2-user
WorkingDirectory=/var/www/flood-heroes

# Start command
ExecStart=/usr/bin/node server.js

# Restart policy
Restart=always
RestartSec=10

# Output logging
StandardOutput=journal
StandardError=journal
SyslogIdentifier=flood-heroes

# Environment
Environment=NODE_ENV=production
EnvironmentFile=/var/www/flood-heroes/.env

# Security settings
NoNewPrivileges=true
PrivateTmp=true

# Resource limits
LimitNOFILE=65536
LimitNPROC=4096

[Install]
WantedBy=multi-user.target
EOF

################################################################################
# CONFIGURE CLOUDWATCH LOGS
################################################################################

echo "Step 9: Configuring CloudWatch logs..."
sudo mkdir -p /opt/aws/amazon-cloudwatch-agent/etc/
sudo tee /opt/aws/amazon-cloudwatch-agent/etc/config.json > /dev/null << EOF
{
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/user-data.log",
            "log_group_name": "/aws/ec2/flood-heroes/user-data",
            "log_stream_name": "{instance_id}"
          },
          {
            "file_path": "/var/www/flood-heroes/logs/app.log",
            "log_group_name": "/aws/ec2/flood-heroes/application",
            "log_stream_name": "{instance_id}"
          }
        ]
      },
      "journal": {
        "log_group_name": "/aws/ec2/flood-heroes/systemd",
        "log_stream_name": "{instance_id}"
      }
    }
  },
  "metrics": {
    "namespace": "FloodHeroes",
    "metrics_collected": {
      "mem": {
        "measurement": [
          {
            "name": "mem_used_percent",
            "rename": "MemoryUtilization",
            "unit": "Percent"
          }
        ],
        "metrics_collection_interval": 60
      },
      "disk": {
        "measurement": [
          {
            "name": "used_percent",
            "rename": "DiskUtilization",
            "unit": "Percent"
          }
        ],
        "metrics_collection_interval": 60,
        "resources": [
          "/"
        ]
      }
    }
  }
}
EOF

# Start CloudWatch agent
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
    -a fetch-config \
    -m ec2 \
    -s \
    -c file:/opt/aws/amazon-cloudwatch-agent/etc/config.json

################################################################################
# CONFIGURE LOG ROTATION
################################################################################

echo "Step 10: Configuring log rotation..."
sudo tee /etc/logrotate.d/flood-heroes > /dev/null << EOF
/var/www/flood-heroes/logs/*.log {
    daily
    rotate 14
    compress
    delaycompress
    notifempty
    create 0640 ec2-user ec2-user
    sharedscripts
    postrotate
        systemctl reload flood-heroes > /dev/null 2>&1 || true
    endscript
}
EOF

################################################################################
# CREATE APPLICATION LOGS DIRECTORY
################################################################################

mkdir -p /var/www/flood-heroes/logs
chown -R ec2-user:ec2-user /var/www/flood-heroes/logs

################################################################################
# SETUP NGINX AS REVERSE PROXY (OPTIONAL)
################################################################################

echo "Step 11: Setting up Nginx as reverse proxy..."
sudo yum install -y nginx

# Configure Nginx
sudo tee /etc/nginx/conf.d/flood-heroes.conf > /dev/null << EOF
upstream nodejs_backend {
    server localhost:3000;
    keepalive 64;
}

server {
    listen 80 default_server;
    listen [::]:80 default_server;
    
    server_name _;
    
    # Logging
    access_log /var/log/nginx/flood-heroes-access.log;
    error_log /var/log/nginx/flood-heroes-error.log;
    
    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    
    # Proxy settings
    location / {
        proxy_pass http://nodejs_backend;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;
        
        # Timeouts
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }
    
    # Static files cache
    location ~* \.(jpg|jpeg|png|gif|ico|css|js|svg|woff|woff2|ttf|eot)$ {
        proxy_pass http://nodejs_backend;
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
    
    # Health check endpoint
    location /health {
        proxy_pass http://nodejs_backend/api/health;
        access_log off;
    }
}
EOF

# Enable and start Nginx
sudo systemctl enable nginx
sudo systemctl start nginx

################################################################################
# FIREWALL CONFIGURATION
################################################################################

echo "Step 12: Configuring firewall..."
# Amazon Linux 2023 doesn't have firewalld by default, security is managed by security groups

################################################################################
# ENABLE AND START SERVICES
################################################################################

echo "Step 13: Enabling services..."

# Don't start the application yet if files aren't uploaded
# sudo systemctl enable flood-heroes
# sudo systemctl start flood-heroes

echo "Services configured (not started yet - waiting for application files)"

################################################################################
# SYSTEM OPTIMIZATION
################################################################################

echo "Step 14: Applying system optimizations..."

# Increase file descriptor limits
sudo tee -a /etc/security/limits.conf > /dev/null << EOF
ec2-user soft nofile 65536
ec2-user hard nofile 65536
EOF

# Optimize sysctl settings
sudo tee -a /etc/sysctl.conf > /dev/null << EOF
# Network optimizations
net.core.somaxconn = 1024
net.ipv4.tcp_max_syn_backlog = 2048
net.ipv4.ip_local_port_range = 10240 65535
net.ipv4.tcp_tw_reuse = 1
EOF

sudo sysctl -p

################################################################################
# HEALTH CHECK SCRIPT
################################################################################

echo "Step 15: Creating health check script..."
sudo tee /usr/local/bin/flood-heroes-health.sh > /dev/null << 'EOF'
#!/bin/bash
# Health check script for Flood Heroes application

HEALTH_URL="http://localhost:3000/api/health"
MAX_RETRIES=3
RETRY_DELAY=5

for i in $(seq 1 $MAX_RETRIES); do
    if curl -f -s -o /dev/null -w "%{http_code}" "$HEALTH_URL" | grep -q "200"; then
        echo "✅ Application is healthy"
        exit 0
    fi
    
    if [ $i -lt $MAX_RETRIES ]; then
        echo "⚠️ Health check failed, retrying in ${RETRY_DELAY}s... ($i/$MAX_RETRIES)"
        sleep $RETRY_DELAY
    fi
done

echo "❌ Application is unhealthy after $MAX_RETRIES attempts"
exit 1
EOF

sudo chmod +x /usr/local/bin/flood-heroes-health.sh

# Add to crontab for monitoring
(crontab -l 2>/dev/null; echo "*/5 * * * * /usr/local/bin/flood-heroes-health.sh >> /var/log/health-check.log 2>&1") | crontab -

################################################################################
# CREATE DEPLOYMENT SCRIPT
################################################################################

echo "Step 16: Creating deployment helper script..."
tee /home/ec2-user/deploy.sh > /dev/null << 'EOF'
#!/bin/bash
# Deployment script for Flood Heroes application

set -e

echo "Starting deployment..."

cd /var/www/flood-heroes

# Pull latest code (if using Git)
# git pull origin main

# Install/update dependencies
npm install --production

# Run database migrations (if any)
# npm run migrate

# Restart application
sudo systemctl restart flood-heroes

# Wait for application to start
sleep 5

# Health check
if /usr/local/bin/flood-heroes-health.sh; then
    echo "✅ Deployment successful!"
else
    echo "❌ Deployment failed - application is not healthy"
    exit 1
fi
EOF

chmod +x /home/ec2-user/deploy.sh
chown ec2-user:ec2-user /home/ec2-user/deploy.sh

################################################################################
# CREATE INFO FILE
################################################################################

echo "Step 17: Creating instance info..."
cat > /home/ec2-user/INSTANCE_INFO.txt << EOF
================================================================================
FLOOD HEROES EC2 INSTANCE INFORMATION
================================================================================

Instance Setup Completed: $(date)
Instance ID: $(ec2-metadata --instance-id | cut -d ' ' -f 2)
Private IP: $(ec2-metadata --local-ipv4 | cut -d ' ' -f 2)
Public IP: $(ec2-metadata --public-ipv4 | cut -d ' ' -f 2)
Availability Zone: $(ec2-metadata --availability-zone | cut -d ' ' -f 2)

================================================================================
APPLICATION DETAILS
================================================================================

Application Directory: /var/www/flood-heroes
Node.js Version: $(node --version)
NPM Version: $(npm --version)
Environment File: /var/www/flood-heroes/.env

================================================================================
SERVICE MANAGEMENT
================================================================================

Check status:
  sudo systemctl status flood-heroes

Start service:
  sudo systemctl start flood-heroes

Stop service:
  sudo systemctl stop flood-heroes

Restart service:
  sudo systemctl restart flood-heroes

View logs:
  sudo journalctl -u flood-heroes -f

================================================================================
DEPLOYMENT
================================================================================

To deploy application files:
  
  From your local machine:
    scp -i flood-heroes-key.pem -r * ec2-user@PUBLIC_IP:/var/www/flood-heroes/
  
  Then on EC2:
    cd /var/www/flood-heroes
    npm install --production
    sudo systemctl restart flood-heroes

Or use the deployment script:
  ./deploy.sh

================================================================================
HEALTH CHECKS
================================================================================

Application health:
  /usr/local/bin/flood-heroes-health.sh
  
Manual check:
  curl http://localhost:3000/api/health

================================================================================
LOGS
================================================================================

Application logs: sudo journalctl -u flood-heroes -f
User data log: tail -f /var/log/user-data.log
Nginx access: tail -f /var/log/nginx/flood-heroes-access.log
Nginx error: tail -f /var/log/nginx/flood-heroes-error.log

================================================================================
DATABASE CONNECTION TEST
================================================================================

Test MySQL connection:
  mysql -h ${DB_HOST} -u ${DB_USER} -p -e "SELECT 1;"

================================================================================
USEFUL COMMANDS
================================================================================

View all services:
  systemctl list-units --type=service --state=running

Check disk space:
  df -h

Check memory:
  free -h

Check CPU:
  top

Network connections:
  netstat -tuln

================================================================================
EOF

chown ec2-user:ec2-user /home/ec2-user/INSTANCE_INFO.txt

################################################################################
# FINAL STEPS
################################################################################

echo "Step 18: Final setup steps..."

# Display instance information
cat /home/ec2-user/INSTANCE_INFO.txt

# Set hostname
INSTANCE_ID=$(ec2-metadata --instance-id | cut -d ' ' -f 2)
sudo hostnamectl set-hostname flood-heroes-${INSTANCE_ID}

################################################################################
# COMPLETION
################################################################################

echo ""
echo "=================================================="
echo "✅ Flood Heroes EC2 Setup Completed Successfully!"
echo "=================================================="
echo ""
echo "Instance is ready for application deployment."
echo "Next steps:"
echo "  1. Upload application files to /var/www/flood-heroes/"
echo "  2. Run: sudo systemctl start flood-heroes"
echo "  3. Check health: /usr/local/bin/flood-heroes-health.sh"
echo ""
echo "See /home/ec2-user/INSTANCE_INFO.txt for more details."
echo ""
echo "Setup completed at: $(date)"
echo "=================================================="

# Signal completion
touch /var/log/user-data-complete.txt
