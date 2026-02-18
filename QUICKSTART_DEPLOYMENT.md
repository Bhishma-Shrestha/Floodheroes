# Quick Start Guide - AWS Deployment

This guide provides the **essential steps** to deploy your Flood Heroes application to AWS. For the complete detailed guide, see [AWS_DEPLOYMENT_GUIDE.md](AWS_DEPLOYMENT_GUIDE.md).

---

## 📋 Prerequisites

- AWS Account
- AWS CLI installed (optional but recommended)
- SSH client (built into Windows 10/11, Mac, Linux)
- Your application files

---

## 🚀 Deployment Steps Overview

### Phase 1: Network Setup (15 min)
1. Create VPC with public and private subnets
2. Configure Internet Gateway
3. Setup route tables

### Phase 2: Database (20 min)
4. Create RDS MySQL instance in private subnet
5. Configure security groups
6. Initialize database schema

### Phase 3: Application Server (30 min)
7. Launch EC2 instance
8. Install Node.js and dependencies
9. Deploy application code
10. Configure auto-start

### Phase 4: Load Balancer (20 min)
11. Create Target Group
12. Create Application Load Balancer
13. Test load balancing

### Phase 5: Auto Scaling (25 min)
14. Create AMI from EC2
15. Create Launch Template
16. Configure Auto Scaling Group

### Phase 6: Monitoring (15 min)
17. Setup S3 for logs
18. Create CloudWatch alarms
19. Configure SNS notifications

---

## 📁 Files Included

### Deployment Documentation
- **AWS_DEPLOYMENT_GUIDE.md** - Complete step-by-step guide with screenshots and explanations

### Configuration Files
- **.env.template** - Environment variables template (copy to .env and fill in your values)

### Automation Scripts
- **ec2-user-data.sh** - EC2 initialization script (paste into User Data when launching EC2)
- **deploy.sh** - Bash deployment script (Mac/Linux)
- **deploy.bat** - Windows deployment script

---

## 🎯 Quick Start (TL;DR)

### 1. Create Infrastructure in AWS Console

```
VPC → Create VPC and more
├── Name: flood-heroes-vpc
├── CIDR: 10.0.0.0/16
├── 2 Public Subnets
└── 2 Private Subnets

RDS → Create Database
├── Engine: MySQL 8.0
├── Instance: db.t3.micro
├── DB Name: FloodHeroesDB
└── Private subnets only

EC2 → Launch Instance
├── AMI: Amazon Linux 2023
├── Type: t3.micro
├── Public subnet
├── User Data: (paste ec2-user-data.sh)
└── Security Group: Allow ports 22, 3000

ALB → Create Load Balancer
├── Type: Application
├── Internet-facing
├── Public subnets
└── Forward to EC2 on port 3000

Auto Scaling → Create ASG
├── Min: 1, Desired: 2, Max: 4
├── Target: CPU 60%
└── Health checks from ALB
```

### 2. Deploy Application

#### Option A: Automated (Recommended)

**On Windows:**
```cmd
# Edit deploy-config.bat with your EC2 details
deploy.bat
```

**On Mac/Linux:**
```bash
# Edit deploy-config.sh with your EC2 details
chmod +x deploy.sh
./deploy.sh
```

#### Option B: Manual

```bash
# 1. Copy files to EC2
scp -i your-key.pem -r * ec2-user@YOUR_EC2_IP:/var/www/flood-heroes/

# 2. SSH to EC2
ssh -i your-key.pem ec2-user@YOUR_EC2_IP

# 3. Install dependencies
cd /var/www/flood-heroes
npm install --production

# 4. Configure environment
cp .env.template .env
nano .env  # Edit with your RDS endpoint and passwords

# 5. Start application
sudo systemctl enable flood-heroes
sudo systemctl start flood-heroes

# 6. Verify
curl http://localhost:3000/api/health
```

### 3. Configure Environment

Edit `.env` file on EC2:

```bash
DB_HOST=your-rds-endpoint.region.rds.amazonaws.com
DB_PASSWORD=your-rds-password
JWT_SECRET=your-random-secret-key
```

Generate JWT secret:
```bash
node -e "console.log(require('crypto').randomBytes(64).toString('hex'))"
```

### 4. Test Deployment

```bash
# Access via ALB
http://your-alb-dns-name

# Health check
http://your-alb-dns-name/api/health
```

---

## 🎨 Architecture Diagram

```
                    Internet
                       |
                       v
          [Application Load Balancer]
                   (Public)
                  Port 80/443
                       |
         +-------------+-------------+
         |                           |
         v                           v
    [EC2 Instance 1]          [EC2 Instance 2]
      (Public Subnet)          (Public Subnet)
      Node.js:3000             Node.js:3000
         |                           |
         +-------------+-------------+
                       |
                       v
                [RDS MySQL]
              (Private Subnet)
                 Port 3306
                       
         CloudWatch ← Logs & Metrics → SNS → Email
                       
         S3 ← ALB Access Logs
```

---

## 🔒 Security Checklist

- ✅ RDS in private subnets (no public access)
- ✅ Security groups restrict traffic:
  - ALB: Only 80/443 from internet
  - EC2: Only 3000 from ALB, 22 from your IP
  - RDS: Only 3306 from EC2
- ✅ `.env` file permissions: 600
- ✅ SSH key file permissions: 400
- ✅ Strong passwords for RDS and JWT
- ✅ Security group rules are minimal (principle of least privilege)

---

## 💰 Cost Estimate

**Monthly costs (without free tier):**
- EC2 (2x t3.micro): ~$15
- RDS (1x db.t3.micro): ~$15
- ALB: ~$18
- Data transfer & S3: ~$10
- **Total: ~$60/month**

**With free tier (first 12 months):**
- ~$20-30/month

**To minimize costs:**
- Use t2.micro/t3.micro (free tier)
- Stop instances when not needed
- Delete resources after testing

---

## 🛠️ Common Commands

### View Application Logs
```bash
ssh -i your-key.pem ec2-user@YOUR_EC2_IP
sudo journalctl -u flood-heroes -f
```

### Restart Application
```bash
sudo systemctl restart flood-heroes
```

### Check Application Status
```bash
sudo systemctl status flood-heroes
```

### Test Database Connection
```bash
mysql -h YOUR_RDS_ENDPOINT -u admin -p
```

### Monitor Resources
```bash
# CPU and Memory
htop

# Disk usage
df -h

# Network connections
netstat -tuln
```

---

## 🆘 Troubleshooting

### Application won't start
```bash
# Check logs
sudo journalctl -u flood-heroes -n 50

# Common issues:
# 1. Missing .env file → copy from .env.template
# 2. Wrong DB credentials → check .env
# 3. Database not accessible → check security groups
# 4. Missing dependencies → run npm install
```

### Can't connect to RDS
```bash
# Test connection
mysql -h YOUR_RDS_ENDPOINT -u admin -p

# Check:
# 1. RDS security group allows EC2 security group
# 2. RDS is in same VPC
# 3. Correct endpoint in .env
```

### Health check failing
```bash
# Test locally on EC2
curl http://localhost:3000/api/health

# If works locally but not via ALB:
# - Check target group health
# - Check security groups allow ALB → EC2
# - Check health check path in target group
```

---

## 📚 Next Steps

After successful deployment:

1. **Add Custom Domain**
   - Register domain in Route 53
   - Create A record pointing to ALB

2. **Enable HTTPS**
   - Request SSL certificate in ACM
   - Add HTTPS listener to ALB

3. **Setup CI/CD**
   - Use AWS CodePipeline
   - Connect to GitHub
   - Auto-deploy on push

4. **Enhanced Monitoring**
   - CloudWatch dashboard
   - Custom metrics
   - Log aggregation

5. **Backup Strategy**
   - RDS automated backups
   - AMI backups
   - Database exports to S3

---

## 📞 Support

For detailed instructions, refer to [AWS_DEPLOYMENT_GUIDE.md](AWS_DEPLOYMENT_GUIDE.md)

For AWS documentation:
- [VPC User Guide](https://docs.aws.amazon.com/vpc/)
- [EC2 User Guide](https://docs.aws.amazon.com/ec2/)
- [RDS User Guide](https://docs.aws.amazon.com/rds/)
- [ELB User Guide](https://docs.aws.amazon.com/elasticloadbalancing/)

---

## 🗑️ Cleanup (Delete Resources)

**Important: Delete in this order to avoid charges:**

1. Auto Scaling Group → Delete
2. Target Group → Deregister targets → Delete
3. Application Load Balancer → Delete
4. EC2 Instances → Terminate all
5. RDS Database → Disable deletion protection → Delete
6. AMIs → Deregister → Delete snapshots
7. S3 Bucket → Empty → Delete
8. CloudWatch Alarms → Delete all
9. SNS Topic → Delete
10. Security Groups → Delete all (except default)
11. VPC → Delete (will delete subnets, route tables, IGW)

---

**🎉 You're ready to deploy! Good luck!**
