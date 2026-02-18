# Windows Authentication Setup - EASY STEPS! 

## ✅ Your Current Setup
- **Server**: BHISHMA\MSSQLSERVER01
- **Authentication**: Windows Authentication (No password needed!)
- **Configuration**: Already updated in `.env`

## 🔧 Enable TCP/IP Protocol (Required!)

Your SQL Server needs TCP/IP enabled for Node.js to connect. Here's how:

### Method 1: Using SQL Server Configuration Manager (Recommended)

1. **Press Windows Key** and type: `SQL Server Configuration Manager`
2. **Open** "SQL Server Configuration Manager" (Run as Administrator if needed)

3. **In the left panel**, expand:
   ```
   SQL Server Network Configuration
   └── Protocols for MSSQLSERVER01
   ```

4. **Right-click on "TCP/IP"** → Click **Enable**

5. **Right-click on "TCP/IP"** again → Click **Properties**

6. **Go to "IP Addresses" tab**, scroll to the bottom:
   - Find **IPAll** section
   - Set **TCP Port**: `1433`
   - Click **OK**

7. **Restart SQL Server Service:**
   - In the left panel, click: `SQL Server Services`
   - Right-click: `SQL Server (MSSQLSERVER01)`
   - Click **Restart**

### Method 2: Quick PowerShell Commands (Run as Administrator)

```powershell
# Check SQL Server service status
Get-Service -Name MSSQL*

# Restart SQL Server service
Restart-Service -Name 'MSSQL$MSSQLSERVER01' -Force

# Or restart all SQL services
Get-Service -Name MSSQL* | Restart-Service -Force
```

## 🗄️ Create the Database

Once TCP/IP is enabled, create the database:

### Option A: Using SSMS (Easy)

1. **Connect to your server** in SSMS (you already did this!)
2. Click **File** → **Open** → **File...**
3. Navigate to: `database\schema.sql`
4. Press **F5** to execute

### Option B: Using Command Line

```powershell
# Navigate to your project folder
cd "c:\Users\sudip\Downloads\Flood-website (2)\Flood-website\Flood-website\Flood-website-master"

# Run the SQL script
sqlcmd -S BHISHMA\MSSQLSERVER01 -E -i database\schema.sql
```

*Note: `-E` means use Windows Authentication (no password needed!)*

## ✅ Test Connection

After enabling TCP/IP and restarting SQL Server:

```powershell
node test-db.js
```

You should see:
```
✅ Connected successfully!
✅ Query executed successfully!
✅ Found tables: Users, ContactMessages, FloodAlerts...
```

## 🚀 Start the Server

Once the test passes:

```powershell
npm start
```

Then open: http://localhost:3000

## 🐛 Still Having Issues?

### Check if SQL Server is Running:
```powershell
Get-Service -Name MSSQL*
```

All services should show: **Running**

If not running:
```powershell
Start-Service -Name 'MSSQL$MSSQLSERVER01'
```

### Check SQL Server Browser:
```powershell
# Start SQL Server Browser service
Start-Service -Name SQLBrowser
Set-Service -Name SQLBrowser -StartupType Automatic
```

### Firewall Check:
```powershell
# Allow SQL Server through firewall (Run as Administrator)
New-NetFirewallRule -DisplayName "SQL Server" -Direction Inbound -Protocol TCP -LocalPort 1433 -Action Allow
```

### Alternative: Use Named Pipes Instead

If TCP/IP doesn't work, edit `.env`:

```env
DB_SERVER=BHISHMA\MSSQLSERVER01
DB_DATABASE=FloodHeroesDB
DB_USE_WINDOWS_AUTH=true
# Remove or comment out these:
# DB_PORT=1433
# DB_ENCRYPT=true
```

## 📝 Quick Summary

Your configuration is already set for Windows Authentication! Just need to:

1. ✅ **Enable TCP/IP** in SQL Server Configuration Manager
2. ✅ **Restart SQL Server** service
3. ✅ **Create database** by running `database\schema.sql` in SSMS
4. ✅ **Test**: Run `node test-db.js`
5. ✅ **Start**: Run `npm start`

---

**You're using Windows Auth correctly - no password needed! Just enable TCP/IP and you're good to go!** 🎉
