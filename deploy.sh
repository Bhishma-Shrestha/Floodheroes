#!/bin/bash
################################################################################
# Flood Heroes - Quick Deployment Script
# Run this from your LOCAL machine to deploy to EC2
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

################################################################################
# CONFIGURATION
################################################################################

echo -e "${BLUE}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║       Flood Heroes AWS Deployment Script                 ║${NC}"
echo -e "${BLUE}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""

# Check if configuration exists
if [ ! -f "deploy-config.sh" ]; then
    echo -e "${YELLOW}⚠️  Configuration file not found. Creating template...${NC}"
    cat > deploy-config.sh << 'EOF'
#!/bin/bash
# Deployment Configuration
# Fill in your values and save this file

# EC2 Instance Details
EC2_USER="ec2-user"
EC2_HOST="YOUR_EC2_PUBLIC_IP_OR_DNS"
KEY_FILE="path/to/your-key.pem"

# Application Directory on EC2
REMOTE_APP_DIR="/var/www/flood-heroes"

# Local Project Directory (leave as . for current directory)
LOCAL_PROJECT_DIR="."

# Files/Directories to exclude from upload (space-separated)
EXCLUDE_ITEMS="node_modules .git .env .vscode .DS_Store *.log"
EOF
    echo -e "${GREEN}✅ Created deploy-config.sh${NC}"
    echo -e "${YELLOW}📝 Please edit deploy-config.sh with your EC2 details and re-run this script${NC}"
    exit 1
fi

# Load configuration
source deploy-config.sh

# Validate configuration
if [ "$EC2_HOST" == "YOUR_EC2_PUBLIC_IP_OR_DNS" ]; then
    echo -e "${RED}❌ Error: Please configure deploy-config.sh with your EC2 details${NC}"
    exit 1
fi

################################################################################
# PRE-FLIGHT CHECKS
################################################################################

echo -e "\n${BLUE}🔍 Running pre-flight checks...${NC}\n"

# Check if key file exists
if [ ! -f "$KEY_FILE" ]; then
    echo -e "${RED}❌ SSH key file not found: $KEY_FILE${NC}"
    exit 1
fi
echo -e "${GREEN}✅ SSH key file found${NC}"

# Check key file permissions
KEY_PERMS=$(stat -f "%A" "$KEY_FILE" 2>/dev/null || stat -c "%a" "$KEY_FILE" 2>/dev/null)
if [ "$KEY_PERMS" != "400" ]; then
    echo -e "${YELLOW}⚠️  Fixing key file permissions...${NC}"
    chmod 400 "$KEY_FILE"
    echo -e "${GREEN}✅ Key file permissions set to 400${NC}"
else
    echo -e "${GREEN}✅ Key file permissions correct${NC}"
fi

# Check if we can connect to EC2
echo -e "${BLUE}🔌 Testing SSH connection...${NC}"
if ssh -i "$KEY_FILE" -o ConnectTimeout=5 -o StrictHostKeyChecking=no "$EC2_USER@$EC2_HOST" "echo 'Connection successful'" &> /dev/null; then
    echo -e "${GREEN}✅ SSH connection successful${NC}"
else
    echo -e "${RED}❌ Cannot connect to EC2 instance${NC}"
    echo -e "${YELLOW}   Check: 1) EC2 is running, 2) Security group allows SSH from your IP, 3) Correct hostname/IP${NC}"
    exit 1
fi

# Check if required files exist
echo -e "${BLUE}📁 Checking required files...${NC}"
REQUIRED_FILES=("server.js" "package.json")
for file in "${REQUIRED_FILES[@]}"; do
    if [ ! -f "$LOCAL_PROJECT_DIR/$file" ]; then
        echo -e "${RED}❌ Required file not found: $file${NC}"
        exit 1
    fi
    echo -e "${GREEN}✅ Found $file${NC}"
done

################################################################################
# BACKUP CURRENT DEPLOYMENT
################################################################################

echo -e "\n${BLUE}💾 Creating backup of current deployment...${NC}"

ssh -i "$KEY_FILE" "$EC2_USER@$EC2_HOST" << 'ENDSSH'
    BACKUP_DIR="/home/ec2-user/backups"
    TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    
    mkdir -p "$BACKUP_DIR"
    
    if [ -d "/var/www/flood-heroes" ]; then
        tar -czf "$BACKUP_DIR/flood-heroes-backup-$TIMESTAMP.tar.gz" \
            -C /var/www flood-heroes \
            --exclude='node_modules' \
            --exclude='*.log' \
            2>/dev/null || true
        
        # Keep only last 5 backups
        cd "$BACKUP_DIR"
        ls -t flood-heroes-backup-*.tar.gz 2>/dev/null | tail -n +6 | xargs rm -f 2>/dev/null || true
        
        echo "✅ Backup created: flood-heroes-backup-$TIMESTAMP.tar.gz"
    else
        echo "ℹ️  No existing deployment to backup"
    fi
ENDSSH

################################################################################
# STOP APPLICATION
################################################################################

echo -e "\n${BLUE}⏸️  Stopping application...${NC}"

ssh -i "$KEY_FILE" "$EC2_USER@$EC2_HOST" << 'ENDSSH'
    if systemctl is-active --quiet flood-heroes; then
        sudo systemctl stop flood-heroes
        echo "✅ Application stopped"
    else
        echo "ℹ️  Application was not running"
    fi
ENDSSH

################################################################################
# UPLOAD FILES
################################################################################

echo -e "\n${BLUE}📤 Uploading application files...${NC}"

# Build rsync exclude parameters
RSYNC_EXCLUDES=""
for item in $EXCLUDE_ITEMS; do
    RSYNC_EXCLUDES="$RSYNC_EXCLUDES --exclude=$item"
done

# Upload files using rsync
rsync -avz --delete \
    -e "ssh -i $KEY_FILE -o StrictHostKeyChecking=no" \
    $RSYNC_EXCLUDES \
    "$LOCAL_PROJECT_DIR/" \
    "$EC2_USER@$EC2_HOST:$REMOTE_APP_DIR/" \
    2>&1 | grep -v "^sending incremental file list$" | grep -v "^sent " | grep -v "^total size is"

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Files uploaded successfully${NC}"
else
    echo -e "${RED}❌ File upload failed${NC}"
    exit 1
fi

################################################################################
# INSTALL DEPENDENCIES
################################################################################

echo -e "\n${BLUE}📦 Installing npm dependencies...${NC}"

ssh -i "$KEY_FILE" "$EC2_USER@$EC2_HOST" << 'ENDSSH'
    cd /var/www/flood-heroes
    
    # Check if package.json changed
    if [ -f "package.json" ]; then
        echo "Installing dependencies..."
        npm install --production
        
        if [ $? -eq 0 ]; then
            echo "✅ Dependencies installed"
        else
            echo "❌ npm install failed"
            exit 1
        fi
    else
        echo "⚠️  package.json not found"
    fi
ENDSSH

################################################################################
# VERIFY ENVIRONMENT FILE
################################################################################

echo -e "\n${BLUE}🔐 Checking environment configuration...${NC}"

ssh -i "$KEY_FILE" "$EC2_USER@$EC2_HOST" << 'ENDSSH'
    if [ ! -f "/var/www/flood-heroes/.env" ]; then
        echo "⚠️  WARNING: .env file not found!"
        echo "    Creating from template..."
        
        if [ -f "/var/www/flood-heroes/.env.template" ]; then
            cp /var/www/flood-heroes/.env.template /var/www/flood-heroes/.env
            chmod 600 /var/www/flood-heroes/.env
            echo "⚠️  Created .env from template - YOU MUST EDIT IT WITH CORRECT VALUES!"
            echo "    Edit: nano /var/www/flood-heroes/.env"
        else
            echo "❌ .env.template not found either!"
        fi
    else
        echo "✅ Environment file exists"
        chmod 600 /var/www/flood-heroes/.env
    fi
ENDSSH

################################################################################
# START APPLICATION
################################################################################

echo -e "\n${BLUE}🚀 Starting application...${NC}"

ssh -i "$KEY_FILE" "$EC2_USER@$EC2_HOST" << 'ENDSSH'
    # Ensure service is enabled
    sudo systemctl enable flood-heroes 2>/dev/null || true
    
    # Start service
    sudo systemctl start flood-heroes
    
    # Wait a bit for startup
    sleep 3
    
    # Check status
    if systemctl is-active --quiet flood-heroes; then
        echo "✅ Application started successfully"
    else
        echo "❌ Application failed to start"
        echo ""
        echo "Last 20 lines of logs:"
        sudo journalctl -u flood-heroes -n 20 --no-pager
        exit 1
    fi
ENDSSH

################################################################################
# HEALTH CHECK
################################################################################

echo -e "\n${BLUE}🏥 Running health check...${NC}"

sleep 5  # Give app more time to initialize

ssh -i "$KEY_FILE" "$EC2_USER@$EC2_HOST" << 'ENDSSH'
    MAX_ATTEMPTS=10
    ATTEMPT=1
    
    while [ $ATTEMPT -le $MAX_ATTEMPTS ]; do
        echo "Attempt $ATTEMPT/$MAX_ATTEMPTS..."
        
        RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/api/health 2>/dev/null)
        
        if [ "$RESPONSE" = "200" ]; then
            echo "✅ Health check passed!"
            curl -s http://localhost:3000/api/health | python3 -m json.tool 2>/dev/null || curl -s http://localhost:3000/api/health
            exit 0
        fi
        
        ATTEMPT=$((ATTEMPT + 1))
        sleep 2
    done
    
    echo "❌ Health check failed after $MAX_ATTEMPTS attempts"
    echo ""
    echo "Checking application logs:"
    sudo journalctl -u flood-heroes -n 30 --no-pager
    exit 1
ENDSSH

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Deployment failed - application is not healthy${NC}"
    echo -e "${YELLOW}💡 Check logs on EC2: sudo journalctl -u flood-heroes -f${NC}"
    exit 1
fi

################################################################################
# DEPLOYMENT INFO
################################################################################

echo -e "\n${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║          🎉 DEPLOYMENT COMPLETED SUCCESSFULLY! 🎉         ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"

echo -e "\n${BLUE}📊 Deployment Summary:${NC}"
echo -e "  • EC2 Host: $EC2_HOST"
echo -e "  • Application Directory: $REMOTE_APP_DIR"
echo -e "  • Deployment Time: $(date)"

echo -e "\n${BLUE}🔗 Access URLs:${NC}"
echo -e "  • Direct EC2: http://$EC2_HOST:3000"
echo -e "  • Health Check: http://$EC2_HOST:3000/api/health"
echo -e "  • ALB: (Check AWS Console for ALB DNS name)"

echo -e "\n${BLUE}📝 Useful Commands:${NC}"
echo -e "  • View logs: ${YELLOW}ssh -i $KEY_FILE $EC2_USER@$EC2_HOST 'sudo journalctl -u flood-heroes -f'${NC}"
echo -e "  • Restart app: ${YELLOW}ssh -i $KEY_FILE $EC2_USER@$EC2_HOST 'sudo systemctl restart flood-heroes'${NC}"
echo -e "  • Check status: ${YELLOW}ssh -i $KEY_FILE $EC2_USER@$EC2_HOST 'sudo systemctl status flood-heroes'${NC}"
echo -e "  • SSH to EC2: ${YELLOW}ssh -i $KEY_FILE $EC2_USER@$EC2_HOST${NC}"

echo -e "\n${GREEN}✨ Done!${NC}\n"
