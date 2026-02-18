# Flood Heroes - Node.js + MS SQL Setup Guide

## 🚀 Quick Setup

### Prerequisites
1. **Node.js** (v14 or higher) - [Download here](https://nodejs.org/)
2. **MS SQL Server** - One of these options:
   - SQL Server Express (Free) - [Download here](https://www.microsoft.com/en-us/sql-server/sql-server-downloads)
   - SQL Server Developer Edition (Free)
   - Azure SQL Database
   - Existing SQL Server instance

### Step 1: Install Node.js Dependencies

Open PowerShell in the project folder and run:

```powershell
npm install
```

This installs:
- `express` - Web server framework
- `mssql` - MS SQL Server driver
- `bcryptjs` - Password hashing
- `jsonwebtoken` - Authentication tokens
- `cors` - Cross-origin resource sharing
- `dotenv` - Environment variables
- `express-validator` - Input validation

### Step 2: Setup MS SQL Server

#### Option A: Install SQL Server Locally

1. Download **SQL Server Express** from Microsoft
2. During installation:
   - Choose "Basic" installation type
   - Note the server name (usually `localhost` or `.\SQLEXPRESS`)
   - Enable "SQL Server and Windows Authentication mode"
   - Set a strong SA password

3. Download **SQL Server Management Studio (SSMS)** - [Download here](https://learn.microsoft.com/en-us/sql/ssms/download-sql-server-management-studio-ssms)

#### Option B: Use Azure SQL Database

1. Create an Azure SQL Database
2. Note the connection details:
   - Server name
   - Database name
   - Username
   - Password

### Step 3: Configure Database Connection

1. Copy `.env.example` to `.env`:

```powershell
Copy-Item .env.example .env
```

2. Edit `.env` file with your database credentials:

```env
# For Local SQL Server
DB_SERVER=localhost
# OR for SQL Server Express:
# DB_SERVER=localhost\SQLEXPRESS

DB_DATABASE=FloodHeroesDB
DB_USER=sa
DB_PASSWORD=YourStrongPassword123
DB_PORT=1433
DB_ENCRYPT=true
DB_TRUST_SERVER_CERTIFICATE=true

PORT=3000
JWT_SECRET=change_this_to_random_string_in_production
NODE_ENV=development
```

**Important Security Notes:**
- Never commit `.env` file to Git (it's already in `.gitignore`)
- Use strong passwords
- Change `JWT_SECRET` to a random string

### Step 4: Create Database Schema

#### Using SSMS (Recommended):

1. Open SQL Server Management Studio
2. Connect to your SQL Server
3. Click "New Query"
4. Open the file: `database/schema.sql`
5. Execute the script (F5)

#### Using Command Line:

```powershell
sqlcmd -S localhost -U sa -P YourPassword -i database\schema.sql
```

This creates:
- Database: `FloodHeroesDB`
- Tables: Users, ContactMessages, FloodAlerts, BlogPosts, WeatherData, EmergencyContacts
- Stored Procedures
- Sample data

### Step 5: Start the Server

```powershell
npm start
```

Or for development with auto-reload:

```powershell
npm run dev
```

You should see:
```
🚀 Flood Heroes server running on http://localhost:3000
📊 API available at http://localhost:3000/api
💾 Environment: development
✅ Connected to MS SQL Server
```

### Step 6: Test the Application

1. Open browser: `http://localhost:3000`
2. Try these features:
   - **Sign Up**: Create a new account (stored in database)
   - **Sign In**: Login with your account
   - **Contact Form**: Send a message (stored in database)
   - **Alerts**: View flood alerts from database

### 🔍 API Endpoints

#### Authentication
- `POST /api/auth/signup` - Register new user
- `POST /api/auth/signin` - Login user
- `GET /api/auth/verify` - Verify JWT token

#### Contact
- `POST /api/contact/submit` - Submit contact form
- `GET /api/contact/messages` - Get all messages (admin)

#### Alerts
- `GET /api/alerts` - Get active flood alerts
- `GET /api/alerts?region=Kathmandu` - Filter by region
- `POST /api/alerts` - Create new alert (admin)
- `PUT /api/alerts/:id` - Update alert (admin)

#### Blog
- `GET /api/blog` - Get all published posts
- `GET /api/blog/:slug` - Get single post
- `POST /api/blog` - Create new post (admin)

### 📊 Database Management

#### View Data in SSMS:

```sql
-- View all users
SELECT * FROM Users;

-- View contact messages
SELECT * FROM ContactMessages ORDER BY CreatedAt DESC;

-- View active alerts
EXEC sp_GetActiveAlerts;

-- View blog posts
SELECT * FROM BlogPosts;
```

#### Common Queries:

```sql
-- Count users
SELECT COUNT(*) as TotalUsers FROM Users;

-- Recent messages
EXEC sp_GetRecentMessages @Top = 10;

-- Alerts by region
SELECT * FROM FloodAlerts WHERE Region = 'Kathmandu' AND IsActive = 1;
```

### 🔧 Troubleshooting

#### Cannot connect to database:

1. Check SQL Server is running:
   ```powershell
   Get-Service -Name MSSQL*
   ```

2. Enable TCP/IP protocol:
   - Open "SQL Server Configuration Manager"
   - Go to "SQL Server Network Configuration" → "Protocols for SQLEXPRESS"
   - Enable TCP/IP
   - Restart SQL Server service

3. Check firewall allows port 1433

#### "Login failed for user" error:

1. Verify SQL Server authentication is enabled
2. Check username and password in `.env`
3. Try Windows Authentication (change connection string)

#### Port 3000 already in use:

Change port in `.env`:
```env
PORT=3001
```

### 📁 Project Structure

```
Flood-website-master/
├── assets/
│   ├── css/
│   ├── js/
│   │   ├── api.js          # API integration functions
│   │   └── script.js       # Original scripts
│   └── img/
├── config/
│   └── db.js               # Database connection
├── database/
│   └── schema.sql          # Database schema
├── routes/
│   ├── auth.js             # Authentication endpoints
│   ├── contact.js          # Contact form endpoints
│   ├── alerts.js           # Flood alerts endpoints
│   └── blog.js             # Blog endpoints
├── *.html                  # Frontend pages
├── server.js               # Express server
├── package.json            # Dependencies
├── .env.example            # Environment template
└── .env                    # Your config (create this)
```

### 🔐 Security Best Practices

1. **Production Environment:**
   - Use strong JWT_SECRET
   - Enable SSL/HTTPS
   - Use environment variables
   - Don't expose error details

2. **Database:**
   - Use least privilege principle
   - Create separate database user (not SA)
   - Regular backups
   - Enable encryption

3. **Authentication:**
   - Passwords are hashed with bcrypt
   - JWT tokens expire in 7 days
   - Add rate limiting for production

### 📝 Next Steps

1. **Add Admin Panel** - Manage alerts, blog posts, messages
2. **Email Notifications** - Send confirmation emails
3. **Real-time Alerts** - Use WebSockets for live updates
4. **Weather API Integration** - Fetch real-time weather data
5. **Deploy to Cloud** - Azure, AWS, or Heroku

### 💡 Tips

- Use `npm run dev` during development (auto-reload)
- Check browser console for API errors
- Use SSMS to inspect database
- API returns JSON responses
- All passwords are hashed (never stored as plain text)

### 📞 Support

For issues or questions:
- Check the browser console for errors
- Check Node.js console for server errors
- Verify database connection in SSMS
- Review API responses in Network tab

---

## 🎉 You're all set!

Your Flood Heroes website now has a complete backend with MS SQL Server integration!
