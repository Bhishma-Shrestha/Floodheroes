# AWS Deployment Guide for Flood Heroes

## 🌟 Deployment Options

### Option 1: AWS Elastic Beanstalk + RDS SQL Server (Recommended)
**Best for:** Easy deployment, managed infrastructure
**Cost:** ~$50-150/month

### Option 2: AWS EC2 + RDS SQL Server
**Best for:** More control, custom configuration
**Cost:** ~$40-120/month

### Option 3: Use PostgreSQL Instead (Cheaper!)
**Best for:** Lower costs, same functionality
**Cost:** ~$15-50/month

---

## 📦 Option 1: Elastic Beanstalk + RDS (Easiest)

### Step 1: Create RDS SQL Server Database

1. **Go to AWS Console** → **RDS**
2. **Click "Create database"**
3. Select:
   - Engine: **Microsoft SQL Server**
   - Edition: **Express** (Free tier eligible) or **Web**
   - Template: **Free tier** (if available) or **Dev/Test**
   - DB instance: **db.t3.micro** or **db.t3.small**
   - Master username: `admin`
   - Master password: Strong password (save this!)
   - Public access: **Yes** (for initial setup)
   - Database name: `FloodHeroesDB`
4. **Create database** (takes 5-10 minutes)
5. **Copy the endpoint**: `your-db.xxxxx.rds.amazonaws.com`

### Step 2: Setup Security Group

1. Go to **RDS** → Your database → **Connectivity & security**
2. Click on the **VPC security group**
3. **Edit inbound rules**
4. Add rule:
   - Type: **MSSQL/Aurora** (port 1433)
   - Source: **Anywhere** (0.0.0.0/0) for testing, then restrict later
5. **Save rules**

### Step 3: Create Database Schema

**Connect using SSMS:**
- Server: `your-rds-endpoint.rds.amazonaws.com,1433`
- Login: `admin`
- Password: Your RDS password
- Run: `database/schema.sql`

**Or use sqlcmd:**
```powershell
sqlcmd -S your-rds-endpoint.rds.amazonaws.com -U admin -P YourPassword -i database\schema.sql
```

### Step 4: Update Environment Variables

Edit `.env`:
```env
DB_SERVER=your-rds-endpoint.rds.amazonaws.com
DB_DATABASE=FloodHeroesDB
DB_USER=admin
DB_PASSWORD=YourRDSPassword
DB_PORT=1433
DB_ENCRYPT=true
DB_TRUST_SERVER_CERTIFICATE=false
# Remove: DB_USE_WINDOWS_AUTH=true

JWT_SECRET=generate-random-32-char-string
NODE_ENV=production
PORT=8080
```

### Step 5: Test Locally with RDS

```powershell
node test-db.js
```

Should connect to AWS RDS!

### Step 6: Deploy to Elastic Beanstalk

**Install EB CLI:**
```powershell
pip install awsebcli
```

**Initialize and deploy:**
```powershell
# Initialize
eb init -p node.js flood-heroes --region us-east-1

# Create environment
eb create flood-heroes-env

# Set environment variables
eb setenv DB_SERVER=your-rds-endpoint.rds.amazonaws.com DB_USER=admin DB_PASSWORD=YourPassword DB_DATABASE=FloodHeroesDB DB_PORT=1433 DB_ENCRYPT=true JWT_SECRET=your-secret NODE_ENV=production

# Deploy
eb deploy

# Open in browser
eb open
```

---

## 🖥️ Option 2: EC2 + RDS

### Step 1-3: Same as Option 1 (Create RDS)

### Step 4: Launch EC2 Instance

1. **EC2 Console** → **Launch Instance**
2. Choose:
   - AMI: **Amazon Linux 2** or **Ubuntu Server**
   - Instance type: **t2.micro** (free tier)
   - Key pair: Create new or use existing
   - Security group: Allow **SSH (22)** and **HTTP (80)**
3. **Launch instance**

### Step 5: Connect and Setup

**SSH into instance:**
```bash
ssh -i your-key.pem ec2-user@your-instance-ip
```

**Install Node.js:**
```bash
curl -fsSL https://rpm.nodesource.com/setup_18.x | sudo bash -
sudo yum install -y nodejs git
```

**Deploy your app:**
```bash
# Clone or upload your code
git clone your-repo-url
cd flood-heroes

# Install dependencies
npm install

# Create .env file
nano .env
# Paste your AWS configuration

# Install PM2 (process manager)
sudo npm install -g pm2

# Start app
pm2 start server.js
pm2 startup
pm2 save
```

**Setup Nginx (optional):**
```bash
sudo yum install nginx -y
sudo systemctl start nginx
# Configure nginx to proxy port 3000
```

---

## 💰 Option 3: PostgreSQL (Cheaper Alternative)

**Cost savings:** PostgreSQL RDS is much cheaper than SQL Server!

### Changes Needed:

1. **Switch from mssql to pg package**
2. **Modify SQL schema** (minor syntax changes)
3. **Update connection code**

Want me to convert your app to PostgreSQL? It will save you $30-100/month!

---

## 📋 Deployment Checklist

### Before Deploying:

- [ ] Create AWS account
- [ ] Create RDS database
- [ ] Run schema.sql on RDS
- [ ] Test connection locally with RDS
- [ ] Update `.env` with production values
- [ ] Change `JWT_SECRET` to random string
- [ ] Add `.env` to `.gitignore` (already done)
- [ ] Setup security groups
- [ ] Configure CORS if needed

### After Deploying:

- [ ] Test all API endpoints
- [ ] Try sign up/sign in
- [ ] Submit contact form
- [ ] Check database for saved data
- [ ] Setup domain name (Route 53)
- [ ] Setup SSL certificate (Certificate Manager)
- [ ] Configure environment variables securely

---

## 🔐 Security Best Practices

**RDS Security:**
```bash
# Restrict security group to only your app
# Source: Your EC2 security group or Elastic Beanstalk environment

# Use secrets manager (better than .env in production)
aws secretsmanager create-secret \
  --name flood-heroes/db \
  --secret-string '{"username":"admin","password":"your-password"}'
```

**Environment Variables on EB:**
```bash
eb setenv \
  DB_SERVER=your-rds.rds.amazonaws.com \
  DB_USER=admin \
  DB_PASSWORD=your-password \
  JWT_SECRET=random-32-chars
```

---

## 💵 Cost Estimate

### With SQL Server:
- RDS SQL Server Express: **$0-30/month** (depends on usage)
- RDS SQL Server Web: **$50-80/month**
- EC2 t2.micro: **Free tier** (12 months) then **$8/month**
- Elastic Beanstalk: **Free** (only pay for EC2)
- **Total: $50-120/month**

### With PostgreSQL:
- RDS PostgreSQL: **Free tier** then **$15-25/month**
- EC2 t2.micro: **$8/month**
- **Total: $15-35/month**

---

## 🚀 Quick Start Commands

**For Elastic Beanstalk:**
```powershell
# 1. Install EB CLI
pip install awsebcli

# 2. Initialize
eb init

# 3. Create RDS first (console), then:
eb create --database

# 4. Deploy
eb deploy
```

**For EC2:**
```bash
# SSH, then:
git clone your-repo
cd flood-heroes
npm install
pm2 start server.js
```

---

## ❓ Which Option Should You Choose?

**Choose Elastic Beanstalk if:**
- ✅ You want easy deployment
- ✅ You prefer managed infrastructure
- ✅ You're new to AWS

**Choose EC2 if:**
- ✅ You want full control
- ✅ You need custom configuration
- ✅ You're comfortable with Linux

**Choose PostgreSQL if:**
- ✅ You want to save money
- ✅ SQL Server features aren't critical
- ✅ You're flexible on database choice

---

## 📞 Need Help?

**Common Issues:**

**Can't connect to RDS:**
- Check security group allows port 1433
- Verify RDS is publicly accessible (for testing)
- Check VPC and subnet settings

**EB deploy fails:**
- Check `package.json` has correct start script
- Verify Node.js version compatibility
- Check logs: `eb logs`

**Database migration:**
- Export from local: SSMS → Tasks → Generate Scripts
- Import to RDS: Run scripts in SSMS connected to RDS

---

**Ready to deploy?** Choose your option and I can provide the exact commands!
