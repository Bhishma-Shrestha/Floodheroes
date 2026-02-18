const Database = require('better-sqlite3');
const path = require('path');
const bcrypt = require('bcryptjs');

const dbPath = path.join(__dirname, '..', 'floodheroes.db');
const db = new Database(dbPath);

// Enable foreign keys
db.pragma('foreign_keys = ON');

// Initialize database schema
function initDatabase() {
    try {
        // Create Users table
        db.exec(`
            CREATE TABLE IF NOT EXISTS Users (
                UserID INTEGER PRIMARY KEY AUTOINCREMENT,
                FirstName TEXT NOT NULL,
                LastName TEXT NOT NULL,
                Email TEXT UNIQUE NOT NULL,
                PasswordHash TEXT NOT NULL,
                CreatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
                UpdatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
                IsActive INTEGER DEFAULT 1,
                LastLogin DATETIME
            );
        `);

        // Create ContactMessages table
        db.exec(`
            CREATE TABLE IF NOT EXISTS ContactMessages (
                MessageID INTEGER PRIMARY KEY AUTOINCREMENT,
                Name TEXT NOT NULL,
                Email TEXT NOT NULL,
                Subject TEXT NOT NULL,
                Message TEXT NOT NULL,
                CreatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
                IsRead INTEGER DEFAULT 0,
                RespondedAt DATETIME
            );
        `);

        // Create FloodAlerts table
        db.exec(`
            CREATE TABLE IF NOT EXISTS FloodAlerts (
                AlertID INTEGER PRIMARY KEY AUTOINCREMENT,
                Title TEXT NOT NULL,
                Description TEXT NOT NULL,
                Region TEXT NOT NULL,
                Severity TEXT NOT NULL CHECK (Severity IN ('Low', 'Medium', 'High', 'Critical')),
                AlertType TEXT NOT NULL,
                IsActive INTEGER DEFAULT 1,
                StartDate DATETIME DEFAULT CURRENT_TIMESTAMP,
                EndDate DATETIME,
                CreatedBy INTEGER,
                CreatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
                UpdatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (CreatedBy) REFERENCES Users(UserID)
            );
        `);

        // Create indexes
        db.exec(`CREATE INDEX IF NOT EXISTS idx_users_email ON Users(Email);`);
        db.exec(`CREATE INDEX IF NOT EXISTS idx_alerts_region ON FloodAlerts(Region);`);
        db.exec(`CREATE INDEX IF NOT EXISTS idx_alerts_active ON FloodAlerts(IsActive);`);

        // Insert sample data if tables are empty
        const alertCount = db.prepare('SELECT COUNT(*) as count FROM FloodAlerts').get();
        
        if (alertCount.count === 0) {
            const insertAlert = db.prepare(`
                INSERT INTO FloodAlerts (Title, Description, Region, Severity, AlertType, IsActive)
                VALUES (?, ?, ?, ?, ?, ?)
            `);

            insertAlert.run('Heavy Monsoon Warning', 'Heavy rainfall expected in next 48 hours. Stay alert and avoid river areas.', 'Kathmandu Valley', 'High', 'Warning', 1);
            insertAlert.run('River Water Level Rising', 'Bagmati River showing increased water levels. Residents near riverbanks should remain cautious.', 'Kathmandu', 'Medium', 'Advisory', 1);
            insertAlert.run('Terai Flood Watch', 'Continuous monitoring of water levels in Terai region due to upstream rainfall.', 'Terai', 'Medium', 'Watch', 1);
            
            console.log('✅ Sample flood alerts inserted');
        }

        console.log('✅ SQLite database initialized successfully!');
        console.log(`📂 Database location: ${dbPath}`);
        
    } catch (error) {
        console.error('❌ Error initializing database:', error);
        throw error;
    }
}

// Initialize on first run
initDatabase();

module.exports = db;
