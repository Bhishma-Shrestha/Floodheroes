# Flood Heroes Website

A comprehensive flood awareness and emergency preparedness website for Nepal, now powered by **Node.js + MS SQL Server** backend.

## ✨ Features

### Frontend
- 📱 Responsive design for all devices
- 🏠 Home page with hero sections
- 📰 Blog system for safety tips and news
- 🌦️ Weather information page
- 🚨 Emergency alerts and warnings
- 📞 Contact form
- 👤 User authentication (Sign up/Sign in)
- ℹ️ About Us and Our Work pages

### Backend (NEW!)
- 🔐 **User Authentication** - Secure signup/signin with JWT tokens
- 🗄️ **MS SQL Database** - All data stored in SQL Server
- 📧 **Contact Form API** - Messages saved to database
- 🚨 **Alert Management** - Create and manage flood alerts
- 📝 **Blog System** - Full-featured blog with categories
- 🔒 **Password Security** - BCrypt hashing for all passwords
- 🌐 **RESTful API** - Clean API endpoints for all features

## 🚀 Quick Start

### 1. Install Dependencies
```bash
npm install
```

### 2. Setup MS SQL Server
- Install SQL Server (Express/Developer/Standard)
- Run `database/schema.sql` to create database

### 3. Configure Environment
Edit `.env` file:
```env
DB_SERVER=localhost
DB_PASSWORD=YourPassword
```

### 4. Start Server
```bash
npm start
```

Visit: `http://localhost:3000`

**📖 See [SETUP.md](SETUP.md) for detailed instructions**

## 📁 Project Structure

```
Flood-website-master/
├── assets/              # Frontend assets
│   ├── css/            # Stylesheets
│   ├── js/             # JavaScript files
│   │   └── api.js      # API integration
│   └── img/            # Images
├── config/             # Backend configuration
│   └── db.js          # Database connection
├── database/           # Database files
│   └── schema.sql     # Database schema
├── routes/             # API routes
│   ├── auth.js        # Authentication
│   ├── contact.js     # Contact form
│   ├── alerts.js      # Flood alerts
│   └── blog.js        # Blog posts
├── *.html             # HTML pages
├── server.js          # Express server
├── package.json       # Dependencies
└── .env              # Configuration (create this)
```

## 🗄️ Database Schema

### Tables:
- **Users** - User accounts with authentication
- **ContactMessages** - Contact form submissions
- **FloodAlerts** - Flood warnings and alerts
- **BlogPosts** - Blog articles and content
- **WeatherData** - Weather information
- **EmergencyContacts** - Emergency phone numbers

## 🔌 API Endpoints

### Authentication
- `POST /api/auth/signup` - Register new user
- `POST /api/auth/signin` - User login
- `GET /api/auth/verify` - Verify JWT token

### Contact
- `POST /api/contact/submit` - Submit contact form
- `GET /api/contact/messages` - Get all messages

### Alerts
- `GET /api/alerts` - Get active flood alerts
- `GET /api/alerts?region=Kathmandu` - Filter by region
- `POST /api/alerts` - Create new alert
- `PUT /api/alerts/:id` - Update alert

### Blog
- `GET /api/blog` - Get all published posts
- `GET /api/blog/:slug` - Get single post by slug
- `POST /api/blog` - Create new post

## 🛠️ Technologies Used

### Frontend
- HTML5, CSS3, JavaScript
- Bootstrap 3.3.7
- jQuery 3.1.1
- Font Awesome 4.7.0

### Backend
- Node.js
- Express.js 4.18.2
- MS SQL Server
- mssql 10.0.1 (SQL Server driver)
- bcryptjs 2.4.3 (Password hashing)
- jsonwebtoken 9.0.2 (JWT authentication)
- express-validator 7.0.1 (Input validation)

## 🔐 Security Features

- ✅ Password hashing with BCrypt
- ✅ JWT token authentication
- ✅ SQL injection protection (parameterized queries)
- ✅ Input validation
- ✅ CORS enabled
- ✅ Environment variables for sensitive data

## 📝 Development

### Start with Auto-reload
```bash
npm run dev
```

### Test Database Connection
```bash
node test-db.js
```

### View Database
Use SQL Server Management Studio (SSMS) or run:
```sql
SELECT * FROM Users;
SELECT * FROM FloodAlerts;
SELECT * FROM ContactMessages;
```

## 🐛 Troubleshooting

See [QUICKSTART.md](QUICKSTART.md) for common issues and solutions.

**Common issues:**
- Database connection errors → Check SQL Server is running
- Port 3000 in use → Change PORT in .env
- Authentication errors → Check JWT_SECRET in .env

## 📚 Documentation

- [SETUP.md](SETUP.md) - Detailed setup guide
- [QUICKSTART.md](QUICKSTART.md) - Quick reference
- `database/schema.sql` - Database documentation

## 🎯 Future Enhancements

- [ ] Admin dashboard
- [ ] Real-time notifications
- [ ] Weather API integration
- [ ] SMS/Email alerts
- [ ] Mobile app
- [ ] Multi-language support

## 📄 License

This project is dedicated to helping people affected by floods in Nepal.

## 👥 Contributing

Contributions welcome! Please read the contribution guidelines first.

## 📞 Support

For questions or issues:
1. Check [SETUP.md](SETUP.md) documentation
2. Run `node test-db.js` to test database
3. Check browser console for frontend errors
4. Check terminal for backend errors

---

**Made with ❤️ for flood awareness and safety in Nepal**



