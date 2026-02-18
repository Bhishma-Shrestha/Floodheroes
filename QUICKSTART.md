# Quick Reference Guide

## 🎯 Quick Start Commands

```powershell
# Install dependencies
npm install

# Start server
npm start

# Start with auto-reload (development)
npm run dev
```

## 📝 Edit Database Configuration

Edit the `.env` file:
```env
DB_SERVER=localhost
DB_PASSWORD=YourActualPassword
```

## 🗄️ Create Database

Run this in PowerShell:
```powershell
sqlcmd -S localhost -U sa -P YourPassword -i database\schema.sql
```

Or use SQL Server Management Studio to run `database/schema.sql`

## 🌐 Access the Website

Open browser: `http://localhost:3000`

## 🔑 Test Features

1. **Sign Up** - Creates account in database
2. **Sign In** - Authenticates from database  
3. **Contact Form** - Saves to database
4. **View Alerts** - Loads from database

## 📊 Database Tables Created

- **Users** - User accounts with hashed passwords
- **ContactMessages** - Contact form submissions
- **FloodAlerts** - Active flood warnings and alerts
- **BlogPosts** - Blog content
- **WeatherData** - Weather information
- **EmergencyContacts** - Emergency contact numbers

## 🛠️ Troubleshooting

**Can't connect to database?**
- Check SQL Server is running
- Verify credentials in `.env`
- Make sure database was created

**Port 3000 in use?**
- Change `PORT=3001` in `.env`

**Need to see errors?**
- Check browser console (F12)
- Check terminal/PowerShell output

## 📁 Important Files

- `server.js` - Main server file
- `config/db.js` - Database connection
- `routes/` - API endpoints
- `database/schema.sql` - Database setup
- `.env` - Your configuration (**don't share this!**)

## 🔐 Security Notes

- Passwords are automatically hashed
- JWT tokens for authentication
- Never commit `.env` to Git
- Change `JWT_SECRET` in production

## 📖 Full Documentation

See [SETUP.md](SETUP.md) for detailed instructions.
