# 🚀 AWS Deployment Guide - Flood Heroes Website
## Complete 3-Tier Architecture Deployment

This guide walks you through deploying your Flood Heroes website on AWS using:
- **Application Load Balancer (ALB)** - Public facing
- **EC2 Auto Scaling Group** - Running Node.js application
- **RDS MySQL** - Private database

---

## 📋 PREREQUISITES

Before starting, ensure you have:
- ✅ AWS Account with admin access
- ✅ AWS CLI installed on your computer
- ✅ Basic understanding of AWS services
- ✅ SSH client (PuTTY for Windows or native SSH)
- ✅ Your application files ready

---

# 🏗️ ARCHITECTURE OVERVIEW

```
Internet
   ↓
Application Load Balancer (Public Subnets)
   ↓
EC2 Auto Scaling Group (Public Subnets)
   ↓  [Node.js + Express]
RDS MySQL (Private Subnets)
```

**Traffic Flow:**
1. User requests → ALB (port 80/443)
2. ALB → EC2 instances (port 3000 - Node.js)
3. EC2 → RDS MySQL (port 3306)

---

---

# 🟩 PHASE 1: NETWORK FOUNDATION (VPC)

**⏱️ Time: 10-15 minutes**

## STEP 1.1 — Create VPC with Wizard

### 🖥️ AWS Console Actions:

1. **Navigate to VPC Console**
   - Services → VPC → **Create VPC**

2. **Choose VPC Settings**
   - Select: **VPC and more** (uses wizard)
   - Click "Preview" to see what will be created

3. **Configure VPC**
   ```
   Name tag: flood-heroes-vpc
   IPv4 CIDR block: 10.0.0.0/16
   IPv6 CIDR block: No IPv6 CIDR block
   Tenancy: Default
   
   Availability Zones: 2
   Number of public subnets: 2
   Number of private subnets: 2
   
   NAT gateways: None (we'll keep it simple)
   VPC endpoints: None
   
   DNS options:
   ✅ Enable DNS hostnames
   ✅ Enable DNS resolution
   ```

4. **Click "Create VPC"**

### 🧠 What AWS Creates Automatically:

✔ **1 VPC** with CIDR 10.0.0.0/16
✔ **2 Public Subnets:**
  - flood-heroes-vpc-subnet-public1-us-east-1a (10.0.0.0/24)
  - flood-heroes-vpc-subnet-public2-us-east-1b (10.0.1.0/24)
✔ **2 Private Subnets:**
  - flood-heroes-vpc-subnet-private1-us-east-1a (10.0.128.0/24)
  - flood-heroes-vpc-subnet-private2-us-east-1b (10.0.129.0/24)
✔ **1 Internet Gateway** (attached to VPC)
✔ **Route Tables:**
  - Public route table (with route to Internet Gateway)
  - Private route table (local only)
✔ **Network ACLs** (default - allow all)

### ✅ Verification:

Navigate to: **VPC → Your VPCs** → Confirm `flood-heroes-vpc` exists

---

## STEP 1.2 — Verify Subnets

### 🖥️ Console: VPC → Subnets

**Verify you have 4 subnets:**

| Name | Type | CIDR | AZ | Auto-assign Public IP |
|------|------|------|----|-----------------------|
| public-subnet-1 | Public | 10.0.0.0/24 | us-east-1a | ✅ Yes |
| public-subnet-2 | Public | 10.0.1.0/24 | us-east-1b | ✅ Yes |
| private-subnet-1 | Private | 10.0.128.0/24 | us-east-1a | ❌ No |
| private-subnet-2 | Private | 10.0.129.0/24 | us-east-1b | ❌ No |

### 🔧 Enable Auto-assign Public IP (if not enabled):

For **each public subnet**:
1. Select subnet
2. Actions → **Edit subnet settings**
3. ✅ Enable auto-assign public IPv4 address
4. Save

---

## STEP 1.3 — Verify Internet Gateway

### 🖥️ Console: VPC → Internet Gateways

**Confirm:**
- Internet Gateway exists
- State: **Attached** to `flood-heroes-vpc`

If missing:
1. Create Internet Gateway
   - Name: `flood-heroes-igw`
2. Actions → **Attach to VPC**
   - Select `flood-heroes-vpc`

---

## STEP 1.4 — Verify Route Tables

### 🖥️ Console: VPC → Route Tables

### 🔵 Public Route Table

**Find the route table associated with PUBLIC subnets:**

1. Look for route table with name containing "public"
2. **Routes tab** should have:
   ```
   Destination       Target
   10.0.0.0/16       local
   0.0.0.0/0         igw-xxxxx (Internet Gateway)
   ```

3. **Subnet associations tab** should show:
   - public-subnet-1
   - public-subnet-2

### 🟣 Private Route Table

**Find the route table for PRIVATE subnets:**

1. Look for route table with name containing "private"
2. **Routes tab** should ONLY have:
   ```
   Destination       Target
   10.0.0.0/16       local
   ```
3. **Subnet associations tab** should show:
   - private-subnet-1
   - private-subnet-2



---

---

# 🟦 PHASE 2: DATABASE LAYER (RDS MYSQL)

**⏱️ Time: 15-20 minutes (+ 10 min wait for DB creation)**

## STEP 2.1 — Create DB Subnet Group

### 🖥️ Console: RDS → Subnet groups → Create DB subnet group

```
Name: flood-heroes-db-subnet-group
Description: Subnet group for Flood Heroes MySQL database
VPC: flood-heroes-vpc

Add Subnets:
  Availability Zones: Select BOTH zones (us-east-1a, us-east-1b)
  Subnets: Select BOTH PRIVATE subnets
    ✅ 10.0.128.0/24 (private-subnet-1)
    ✅ 10.0.129.0/24 (private-subnet-2)
```

**Click "Create"**

---

## STEP 2.2 — Create Database Security Group

### 🖥️ Console: EC2 → Security Groups → Create

```
Security group name: flood-heroes-db-sg
Description: Allow MySQL access from application servers
VPC: flood-heroes-vpc
```

**Inbound Rules:**
```
Type: MySQL/Aurora
Protocol: TCP
Port: 3306
Source: Custom (we'll update this after creating EC2 security group)
Description: MySQL from app servers
```

**Outbound Rules:**
```
Leave default (All traffic to 0.0.0.0/0)
```

**Click "Create security group"**

### 📝 Note: Save the Security Group ID (e.g., sg-0123456789abcdef0)

---

## STEP 2.3 — Launch RDS MySQL Instance

### 🖥️ Console: RDS → Databases → Create database

### Database Creation Method:
```
Choose: Standard create
```

### Engine Options:
```
Engine type: MySQL
Edition: MySQL Community
Engine version: MySQL 8.0.35 (or latest 8.0.x)
```

### Templates:
```
For learning/testing: Free tier (db.t3.micro)
For production: Production (db.t3.small or larger)
```

### Settings:
```
DB instance identifier: flood-heroes-db
Credentials Settings:
  Master username: admin
  Master password: [Create a STRONG password]
  Confirm password: [Same password]
  
  ⚠️ CRITICAL: Save this password securely! You'll need it for the application.
```

### Instance Configuration:
```
DB instance class: 
  - Free tier: db.t3.micro (1 vCPU, 1 GB RAM)
  - Production: db.t3.small or larger
  
Burstable classes: db.t3.micro
```

### Storage:
```
Storage type: General Purpose SSD (gp3)
Allocated storage: 20 GB (minimum)
Storage autoscaling: ✅ Enable (max 100 GB)
```

### Availability & Durability:
```
Multi-AZ deployment:
  - Free tier: Single DB instance
  - Production: ✅ Multi-AZ DB instance (recommended)
```

### Connectivity:
```
Virtual private cloud (VPC): flood-heroes-vpc
DB subnet group: flood-heroes-db-subnet-group
Public access: ❌ No (IMPORTANT!)
VPC security group: Choose existing
  - Select: flood-heroes-db-sg
Availability Zone: No preference
Database port: 3306
```

### Database Authentication:
```
Database authentication options:
  ✅ Password authentication
```

### Monitoring:
```
✅ Enable Enhanced monitoring (optional, free tier has limits)
Monitoring Role: Default
Granularity: 60 seconds
```

### Additional Configuration:

**Database Options:**
```
Initial database name: FloodHeroesDB
  (This creates the database automatically)
DB parameter group: default.mysql8.0
Option group: default:mysql-8-0
```

**Backup, Encryption & Maintenance:**
- Enable automated backups (7 days for production, 1 day for testing)
- Enable encryption (recommended)
- Enable auto minor version upgrade
- Deletion protection: Enable for production, disable for testing

### 🚀 Click "Create database"

### ⏱️ Wait Time: ~10-15 minutes for database to become **Available**

---

## STEP 2.4 — Wait and Retrieve Database Endpoint

### 🖥️ Console: RDS → Databases

1. **Wait** until Status shows "Available" (refresh the page)
2. Click on `flood-heroes-db`
3. Under **Connectivity & security** tab:
   - Find **Endpoint** (looks like: `flood-heroes-db.c9abcdef1234.us-east-1.rds.amazonaws.com`)
   - Find **Port** (should be 3306)

### 📝 SAVE THIS INFORMATION:
```
DB_HOST=flood-heroes-db.c9abcdef1234.us-east-1.rds.amazonaws.com
DB_PORT=3306
DB_USER=admin
DB_PASSWORD=[your password]
DB_DATABASE=FloodHeroesDB
```

---

---

# � PHASE 3: EC2 SETUP & APPLICATION DEPLOYMENT

**⏱️ Time: 20-30 minutes**

## STEP 3.1 — Create EC2 Security Group

### 🖥️ Console: EC2 → Security Groups → Create

```
Security group name: flood-heroes-app-sg
Description: Security group for Flood Heroes application servers
VPC: flood-heroes-vpc
```

### Inbound Rules:

| Type | Protocol | Port | Source | Description |
|------|----------|------|--------|-------------|
| Custom TCP | TCP | 3000 | Custom: (ALB SG - add later) | Node.js from ALB |
| SSH | TCP | 22 | My IP | SSH access |
| HTTP | TCP | 80 | 0.0.0.0/0 | HTTP (if needed) |

**For now, add these:**
```
Rule 1:
  Type: Custom TCP
  Port: 3000
  Source: 0.0.0.0/0 (we'll restrict this later to ALB only)
  Description: Node.js application

Rule 2:
  Type: SSH
  Port: 22
  Source: My IP (automatically detects your IP)
  Description: SSH access for management
```

### Outbound Rules:
```
Leave default: All traffic to 0.0.0.0/0
```

**Click "Create security group"**

### 📝 Save the Security Group ID

---

## STEP 3.2 — Update Database Security Group

### 🖥️ Console: EC2 → Security Groups → flood-heroes-db-sg

1. Select `flood-heroes-db-sg`
2. **Inbound rules** tab → **Edit inbound rules**
3. **Delete** the existing MySQL rule (if any with source 0.0.0.0/0 or Custom)
4. **Add rule**:
   ```
   Type: MySQL/Aurora
   Protocol: TCP
   Port: 3306
   Source: Select "Custom" then choose "flood-heroes-app-sg" security group
   Description: MySQL from app servers
   ```
5. **Save rules**

### 🧠 What This Does:

Now **ONLY** EC2 instances with `flood-heroes-app-sg` can connect to the database.
Internet traffic = blocked ✅

---

## STEP 3.3 — Create Key Pair for SSH

### 🖥️ Console: EC2 → Key Pairs → Create key pair

```
Name: flood-heroes-key
Key pair type: RSA
Private key file format: 
  - Windows with PuTTY: .ppk
  - Mac/Linux/Windows PowerShell: .pem
```

**Click "Create key pair"**

### 📁 Download and Save:
- File will auto-download: `flood-heroes-key.pem` or `flood-heroes-key.ppk`
- **Save it securely** - you can't download it again!
- **For .pem files on Mac/Linux/Windows:**
  ```bash
  chmod 400 flood-heroes-key.pem
  ```

---

## STEP 3.4 — Launch Test EC2 Instance

### 🖥️ Console: EC2 → Instances → Launch instances

### Name and Tags:
```
Name: flood-heroes-app-test
```

### Application and OS Images (AMI):
```
Quick Start: Amazon Linux
Amazon Machine Image: Amazon Linux 2023 AMI (free tier eligible)
Architecture: 64-bit (x86)
```

### Instance Type:
```
Instance type: t2.micro (free tier) or t3.micro
```

### Key Pair:
```
Key pair name: flood-heroes-key (the one you just created)
```

### Network Settings:

**Click "Edit"**

```
VPC: flood-heroes-vpc
Subnet: Select one of the PUBLIC subnets (e.g., public-subnet-1)
Auto-assign public IP: Enable
Firewall (security groups): Select existing security group
  - Select: flood-heroes-app-sg
```

### Configure Storage:
```
Size: 8 GB (default, sufficient)
Volume type: gp3
Delete on termination: ✅ Enabled
```

### Advanced Details:

**IAM instance profile:**
```
None (or select LabInstanceProfile if available)

⚠️ Note: If using AWS Academy/Lab account, you may not have 
permission to create IAM roles. Leave this blank - your app 
will work fine without it. You'll just check logs via SSH.
```

**User data** (scroll to bottom):

Paste this script (it will auto-install everything on boot):

```bash
#!/bin/bash
# Flood Heroes Application Setup Script
# This runs automatically when EC2 instance launches

# Update system
sudo yum update -y

# Install Node.js 18.x
curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -
sudo yum install -y nodejs

# Install Git
sudo yum install -y git

# Install MySQL client (for testing DB connection)
sudo yum install -y mysql

# Create application directory
sudo mkdir -p /var/www/flood-heroes
sudo chown ec2-user:ec2-user /var/www/flood-heroes
cd /var/www/flood-heroes

# Clone application (replace with your GitHub repo if you have one)
# For now, we'll create a placeholder
echo "Application will be deployed manually" > README.txt

# Create systemd service for auto-start
sudo tee /etc/systemd/system/flood-heroes.service > /dev/null <<EOF
[Unit]
Description=Flood Heroes Node.js Application
After=network.target

[Service]
Type=simple
User=ec2-user
WorkingDirectory=/var/www/flood-heroes
ExecStart=/usr/bin/node server.js
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal
SyslogIdentifier=flood-heroes

Environment=NODE_ENV=production
EnvironmentFile=/var/www/flood-heroes/.env

[Install]
WantedBy=multi-user.target
EOF

# Don't start service yet (we need to upload application files first)
# sudo systemctl enable flood-heroes
# sudo systemctl start flood-heroes

# Log completion
echo "EC2 setup completed at $(date)" >> /var/log/user-data.log
```

### Summary:
- Review all settings
- **Click "Launch instance"**

### ⏱️ Wait 2-3 minutes for instance to be in **Running** state

---

## STEP 3.5 — Connect to EC2 and Deploy Application

### 🔌 Connect via SSH:

#### On Windows (PowerShell):
```powershell
ssh -i "C:\path\to\flood-heroes-key.pem" ec2-user@YOUR_EC2_PUBLIC_IP
```

#### On Mac/Linux:
```bash
chmod 400 flood-heroes-key.pem
ssh -i flood-heroes-key.pem ec2-user@YOUR_EC2_PUBLIC_IP
```

### 📍 Find Your EC2 Public IP:
- Console: EC2 → Instances → Select instance
- Copy **Public IPv4 address**

---

## STEP 3.6 — Upload Application Files

### Option A: Using SCP (from your computer)

```bash
# Navigate to your project folder on your local machine
cd "C:\Users\sudip\Downloads\Flood-website (2)\Flood-website\Flood-website\Flood-website-master"

# Copy all files to EC2
scp -i "C:\path\to\flood-heroes-key.pem" -r * ec2-user@YOUR_EC2_IP:/var/www/flood-heroes/
```

### Option B: Using Git (if you have a GitHub repo)

SSH into EC2, then:
```bash
cd /var/www/flood-heroes
git clone https://github.com/YOUR_USERNAME/YOUR_REPO.git .
```

### Option C: Manual upload via AWS Console (Session Manager)

#### Method 1: EC2 Instance Connect (Browser-based)

1. **Go to EC2 Console** → Instances
2. Select your instance `flood-heroes-app-test`
3. Click **Connect** button (top right)
4. Choose **EC2 Instance Connect** tab
5. Click **Connect** (opens browser terminal)

Once connected, you have two options for getting files:

**Option C1: Create files manually**
```bash
cd /var/www/flood-heroes
nano server.js
# Paste your code, then Ctrl+O, Enter, Ctrl+X
# Repeat for each file
```

**Option C2: Download from cloud storage**
```bash
cd /var/www/flood-heroes

# If you uploaded to GitHub Gist (quick solution):
wget https://gist.githubusercontent.com/YOUR_USERNAME/GIST_ID/raw/server.js

# Or use curl:
curl -o server.js https://your-file-url.com/server.js

# For multiple files, zip them first, upload to S3/Dropbox/Google Drive, then:
wget https://your-shared-link.com/flood-heroes.zip
unzip flood-heroes.zip
```

**Option C3: Paste via browser**
- Use EC2 Instance Connect terminal
- Create each file with `nano filename.js`
- Copy content from your local files
- Paste into the terminal (right-click in browser)
- Save each file

#### Method 2: Quick Setup via Copy-Paste

If you don't want to transfer all files, create a minimal setup:

```bash
cd /var/www/flood-heroes

# Create basic server.js
cat > server.js << 'EOF'
const express = require('express');
const mysql = require('mysql2/promise');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// Database connection pool
const pool = mysql.createPool({
  host: process.env.DB_HOST,
  port: process.env.DB_PORT,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_DATABASE,
  waitForConnections: true,
  connectionLimit: 10
});

app.use(express.json());
app.use(express.static('public'));

// Health check
app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', message: 'Flood Heroes API is running' });
});

// Start server
app.listen(PORT, '0.0.0.0', () => {
  console.log(\`🚀 Flood Heroes server running on http://0.0.0.0:\${PORT}\`);
});
EOF

# Create package.json
cat > package.json << 'EOF'
{
  "name": "flood-heroes",
  "version": "1.0.0",
  "main": "server.js",
  "dependencies": {
    "express": "^4.18.2",
    "mysql2": "^3.6.0",
    "dotenv": "^16.3.1",
    "bcryptjs": "^2.4.3",
    "jsonwebtoken": "^9.0.2",
    "cors": "^2.8.5"
  }
}
EOF

# Install dependencies
npm install

echo "✅ Basic setup complete!"
```

**Note:** This creates a minimal working server. You'll need to add your routes, database schema, and other application logic later.

---

## STEP 3.7 — Configure Environment Variables

### SSH into EC2:
```bash
cd /var/www/flood-heroes
nano .env
```

### Paste this configuration:

```bash
# Server Configuration
NODE_ENV=production
PORT=3000

# Database Configuration - RDS MySQL
DB_HOST=flood-heroes-db.c9abcdef1234.us-east-1.rds.amazonaws.com
DB_PORT=3306
DB_USER=admin
DB_PASSWORD=YOUR_RDS_PASSWORD
DB_DATABASE=FloodHeroesDB

# JWT Secret (generate a random string)
JWT_SECRET=your-super-secret-jwt-key-change-this-in-production

# Application Settings
APP_NAME=Flood Heroes
APP_URL=http://your-alb-dns-name
```

**Replace:**
- `DB_HOST` with your actual RDS endpoint
- `DB_PASSWORD` with your actual RDS password
- `JWT_SECRET` with a random secure string

**Save:** `Ctrl+O`, `Enter`, `Ctrl+X`

---

## STEP 3.8 — Initialize Database

### Test Database Connection:

```bash
mysql -h flood-heroes-db.c9abcdef1234.us-east-1.rds.amazonaws.com -P 3306 -u admin -p
```

Enter password when prompted.

### Run Database Schema:

```bash
mysql -h YOUR_RDS_ENDPOINT -u admin -p FloodHeroesDB < database/schema-mysql.sql
```

Or manually:
```bash
mysql -h YOUR_RDS_ENDPOINT -u admin -p
```

Then:
```sql
USE FloodHeroesDB;
SOURCE /var/www/flood-heroes/database/schema-mysql.sql;
SHOW TABLES;
EXIT;
```

### ✅ Verify:
You should see tables: `Users`, `ContactMessages`, `FloodAlerts`, `BlogPosts`

---

## STEP 3.9 — Install Dependencies and Start Application

```bash
cd /var/www/flood-heroes

# Install npm packages
npm install

# Test application manually
node server.js
```

### ✅ Expected Output:
```
🚀 Flood Heroes server running on http://localhost:3000
📊 API available at http://localhost:3000/api
💾 Environment: production
✅ Connected to MySQL Database
```

### Test from your computer:
```
http://YOUR_EC2_PUBLIC_IP:3000
```

**⚠️ If it doesn't work:**
- Check security group allows port 3000
- Check if Node.js is running: `ps aux | grep node`
- Check logs: `journalctl -u flood-heroes -f`

### Stop test server:
Press `Ctrl+C`

---

## STEP 3.10 — Setup Auto-Start with Systemd

```bash
# Enable service to start on boot
sudo systemctl enable flood-heroes

# Start service now
sudo systemctl start flood-heroes

# Check status
sudo systemctl status flood-heroes

# View logs
sudo journalctl -u flood-heroes -f
```

### ✅ Verification:

```bash
curl http://localhost:3000/api/health
```

Should return:
```json
{"status":"ok","message":"Flood Heroes API is running"}
```

---

---

# 🟥 PHASE 4: LOAD BALANCER (ALB)

**⏱️ Time: 15-20 minutes**

## STEP 4.1 — Create ALB Security Group

### 🖥️ Console: EC2 → Security Groups → Create

```
Security group name: flood-heroes-alb-sg
Description: Allow HTTP/HTTPS traffic to ALB
VPC: flood-heroes-vpc
```

### Inbound Rules:

| Type | Protocol | Port | Source | Description |
|------|----------|------|--------|-------------|
| HTTP | TCP | 80 | 0.0.0.0/0 | Public HTTP |
| HTTPS | TCP | 443 | 0.0.0.0/0 | Public HTTPS (future) |

```
Rule 1:
  Type: HTTP
  Port: 80
  Source: 0.0.0.0/0
  Description: Allow HTTP from internet

Rule 2:
  Type: HTTPS
  Port: 443
  Source: 0.0.0.0/0
  Description: Allow HTTPS from internet (optional)
```

### Outbound Rules:
```
Type: Custom TCP
Port: 3000
Destination: flood-heroes-app-sg
Description: Forward to application servers
```

**Create security group**

---

## STEP 4.2 — Update EC2 Security Group

### 🖥️ Console: EC2 → Security Groups → flood-heroes-app-sg

1. Select `flood-heroes-app-sg`
2. **Edit inbound rules**
3. **Delete** the existing port 3000 rule (with source 0.0.0.0/0)
4. **Add rule**:
   ```
   Type: Custom TCP
   Port: 3000
   Source: Select "Custom" then choose "flood-heroes-alb-sg" security group
   Description: Node.js from ALB only
   ```
5. **Save**

### 🧠 Result:

Now ONLY the ALB can access your EC2 instances on port 3000.
Direct public access to EC2 = blocked ✅

---

## STEP 4.3 — Create Target Group

### 🖥️ Console: EC2 → Target Groups → Create target group

### Choose a target type:
```
✅ Instances
```
**Click Next**

### Specify group details:

**Basic configuration:**
```
Target group name: flood-heroes-tg
Protocol: HTTP
Port: 3000
VPC: flood-heroes-vpc
Protocol version: HTTP1
```

**Health checks:**
```
Health check protocol: HTTP
Health check path: /api/health
Advanced health check settings:
  Healthy threshold: 2
  Unhealthy threshold: 3
  Timeout: 5 seconds
  Interval: 30 seconds
  Success codes: 200
```

**Click Next**

---

### Register targets:

1. **Select your EC2 instance** `flood-heroes-app-test`
2. **Ports for the selected instances:** 3000
3. **Click "Include as pending below"**
4. **Create target group**

### ⏱️ Wait 1-2 minutes, then refresh

**Health status** should change from **Unused** → **Initial** → **Healthy**

---

## STEP 4.4 — Create Application Load Balancer

### 🖥️ Console: EC2 → Load Balancers → Create load balancer

**Choose: Application Load Balancer** → Create

### Basic configuration:
```
Load balancer name: flood-heroes-alb
Scheme: Internet-facing
IP address type: IPv4
```

### Network mapping:
```
VPC: flood-heroes-vpc
Mappings: Select BOTH Availability Zones
  ✅ us-east-1a → public-subnet-1
  ✅ us-east-1b → public-subnet-2
```

### Security groups:
```
Remove: default security group
Add: flood-heroes-alb-sg
```

### Listeners and routing:

**Listener 1:**
```
Protocol: HTTP
Port: 80
Default action: Forward to
Target group: flood-heroes-tg
```

### Summary:
- Review all settings
- **Create load balancer**

### ⏱️ Wait 3-5 minutes for ALB to become **Active**

---

## STEP 4.5 — Test Load Balancer

### 🖥️ Console: EC2 → Load Balancers

1. Select `flood-heroes-alb`
2. Copy **DNS name** (looks like: `flood-heroes-alb-123456789.us-east-1.elb.amazonaws.com`)
3. Open in browser:

```
http://flood-heroes-alb-123456789.us-east-1.elb.amazonaws.com
```

### ✅ You should see your Flood Heroes website!

Test API:
```
http://flood-heroes-alb-123456789.us-east-1.elb.amazonaws.com/api/health
```

---

---

# 🟫 PHASE 5: AUTO SCALING

**⏱️ Time: 20-25 minutes**

## STEP 5.1 — Create AMI from Running Instance

### 🖥️ Console: EC2 → Instances

1. Select `flood-heroes-app-test`
2. **Actions** → **Image and templates** → **Create image**

```
Image name: flood-heroes-app-v1
Image description: Flood Heroes application - production ready
Tags:
  Application: FloodHeroes
  Version: 1.0
```

**Click "Create image"**

### ⏱️ Wait 5-10 minutes for AMI to become **Available**

### 🖥️ Check: EC2 → AMIs

Wait until Status = **Available**

---

## STEP 5.2 — Create Launch Template

### 🖥️ Console: EC2 → Launch Templates → Create launch template

### Launch template name and description:
```
Launch template name: flood-heroes-lt
Template version description: Initial production template
```

### Application and OS Images (AMI):
```
✅ My AMIs → Owned by me
Select: flood-heroes-app-v1
```

### Instance type:
```
Instance type: t3.micro (or t2.micro for free tier)
```

### Key pair:
```
Key pair name: flood-heroes-key
```

### Network settings:
```
Subnet: Don't include in launch template (we'll specify in ASG)
Firewall (security groups): Select existing
  - flood-heroes-app-sg
```

### Advanced details:

**IAM instance profile:**
```
None (or LabInstanceProfile if available)
```

**User data:** (This updates the app on launch)

```bash
#!/bin/bash
cd /var/www/flood-heroes

# Pull latest code if using Git
# git pull origin main

# Restart application
sudo systemctl restart flood-heroes

# Log startup
echo "Instance started at $(date)" >> /var/log/startup.log
```

**Create launch template**

---

## STEP 5.3 — Create Auto Scaling Group

### 🖥️ Console: EC2 → Auto Scaling Groups → Create Auto Scaling group

### Step 1: Choose launch template

```
Auto Scaling group name: flood-heroes-asg
Launch template: flood-heroes-lt (select the one you just created)
Version: Latest
```

**Next**

---

### Step 2: Choose instance launch options

**Network:**
```
VPC: flood-heroes-vpc
Availability Zones and subnets: Select BOTH public subnets
  ✅ public-subnet-1 (us-east-1a)
  ✅ public-subnet-2 (us-east-1b)
```

**Next**

---

### Step 3: Configure advanced options

**Load balancing:**
```
✅ Attach to an existing load balancer
Choose from your load balancer target groups:
  Select: flood-heroes-tg
```

**Health checks:**
```
Health check grace period: 300 seconds
Additional health check types:
  ✅ Turn on Elastic Load Balancing health checks
```

**Next**

---

### Step 4: Configure group size and scaling

**Group size:**
```
Desired capacity: 2
Minimum capacity: 1
Maximum capacity: 4
```

**Scaling policies:**
```
✅ Target tracking scaling policy
Policy name: flood-heroes-scaling-policy
Metric type: Average CPU utilization
Target value: 60
Instances need: 300 seconds warm up
```

### 🧠 What This Does:

- Maintains 2 instances running
- If one fails, automatically replaces it
- If CPU > 60%, adds more instances (up to 4)
- If CPU < 60%, removes instances (down to 1)

**Next**

---

### Step 5: Add tags

```
Tag 1:
  Key: Name
  Value: flood-heroes-asg-instance
  Tag new instances: ✅ Yes

Tag 2:
  Key: Application
  Value: FloodHeroes
  Tag new instances: ✅ Yes

Tag 3:
  Key: Environment
  Value: Production
  Tag new instances: ✅ Yes
```

**Next**

---

### Step 7: Review

Review all settings

**Create Auto Scaling group**

---

### ⏱️ Wait 5-10 minutes

Auto Scaling will:
1. Launch 2 new EC2 instances
2. Register them with the target group
3. Wait for health checks to pass

### 🖥️ Monitor: EC2 → Instances

You should see:
- Original test instance (optional - can terminate later)
- 2 new instances from ASG with names like `flood-heroes-asg-instance`

### 🖥️ Monitor: EC2 → Target Groups → flood-heroes-tg

**Targets tab** should show 2+ instances as **Healthy**

---

## STEP 5.4 — Test Auto Scaling

### 🧪 Test 1: Auto Healing

1. **Terminate one instance** manually
2. Wait 2-3 minutes
3. ASG automatically launches a replacement

### 🧪 Test 2: Scaling Up (Simulate Load)

SSH into one instance:
```bash
# Install stress tool
sudo yum install -y stress

# Generate CPU load
stress --cpu 2 --timeout 600
```

Wait 5-10 minutes:
- Auto Scaling detects high CPU (via target tracking policy)
- ASG launches additional instances

### 🧪 Test 3: Load Balancing

Access ALB multiple times:
```bash
for i in {1..10}; do curl http://YOUR-ALB-DNS/api/health; done
```

Traffic distributes across multiple instances.

---

---

# � PHASE 6: FINAL TESTING & VERIFICATION

**⏱️ Time: 15 minutes**

## STEP 6.1 — Full System Test


**⏱️ Time: 15 minutes**

## STEP 6.1 — Full System Test

### ✅ Test 1: Website Access

```
http://YOUR-ALB-DNS
```

**Verify:**
- Home page loads
- All assets (CSS, JS, images) load
- Navigation works

---

### ✅ Test 2: API Endpoints

```bash
# Health check
curl http://YOUR-ALB-DNS/api/health

# Test sign-up (POST)
curl -X POST http://YOUR-ALB-DNS/api/auth/signup \
  -H "Content-Type: application/json" \
  -d '{"firstName":"Test","lastName":"User","email":"test@example.com","password":"Test123!"}'

# Test login (POST)
curl -X POST http://YOUR-ALB-DNS/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"Test123!"}'
```

---

### ✅ Test 3: Database Connectivity

SSH into EC2:
```bash
mysql -h YOUR-RDS-ENDPOINT -u admin -p -e "SELECT * FROM Users;"
```

---

## STEP 6.2 — Verify Security

- RDS in private subnets
- ALB security group allows port 80/443 from internet
- EC2 security group allows port 3000 from ALB only
- RDS security group allows port 3306 from EC2 only

---

# 🆘 TROUBLESHOOTING

## Website not accessible
- Check ALB state = Active
- Verify target group has healthy targets  
- Check security groups allow traffic
- Restart application: `sudo systemctl restart flood-heroes`
- Check logs: `sudo journalctl -u flood-heroes -n 100`

## Database connection failed
- Verify RDS status = Available
- Check security group allows EC2 → RDS on port 3306
- Test connection: `mysql -h YOUR-RDS-ENDPOINT -u admin -p`

---

---

# 🎉 CONGRATULATIONS!

You have successfully deployed a **production-ready, scalable, 3-tier web application** on AWS!

## What You Built:

✅ **Multi-AZ Architecture** - High availability across 2 availability zones
✅ **Auto Scaling** - Handles traffic spikes automatically
✅ **Load Balancing** - Distributes traffic evenly
✅ **Database Isolation** - MySQL in private subnet (secure!)
✅ **Infrastructure as Code Ready** - Can be automated with Terraform/CloudFormation

---

## Next Steps:

1. 🌐 **Add a custom domain name** (Route 53)
2. 🔒 **Enable HTTPS** with SSL certificate
3. 🚀 **Setup CI/CD pipeline** for automated deployments
4. 📊 **Add application-level monitoring** (New Relic, Datadog)
5. 💾 **Implement database backups** and disaster recovery
6. 🧪 **Setup staging environment** for testing

---

## Important URLs to Save:

```
Application:      http://YOUR-ALB-DNS
API Health:       http://YOUR-ALB-DNS/api/health
AWS Console:      https://console.aws.amazon.com
```

---

## Clean Up (When Done Testing):

To avoid charges, delete resources in this order:

1. Auto Scaling Group → Delete
2. Target Group → Deregister targets → Delete
3. ALB → Delete
4. EC2 Instances → Terminate
5. RDS Database → Delete (disable protection first)
6. AMIs & Snapshots → Deregister/Delete
7. Security Groups → Delete
8. VPC → Delete (deletes subnets, route tables, IGW)

---

**🎓 You're now an AWS Deployment Expert!**

Keep this guide for reference and share your success! 🚀
