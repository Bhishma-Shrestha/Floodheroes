const mysql = require('mysql2/promise');
require('dotenv').config();

// Database configuration
const config = {
    host: process.env.DB_HOST || 'localhost',
    port: parseInt(process.env.DB_PORT) || 3306,
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_DATABASE || 'FloodHeroesDB',
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0,
    enableKeepAlive: true,
    keepAliveInitialDelay: 0
};

// Create a connection pool
const pool = mysql.createPool(config);

// Test the connection
pool.getConnection()
    .then(connection => {
        console.log('✅ Connected to MySQL Database');
        console.log('📊 Database:', config.database);
        connection.release();
    })
    .catch(err => {
        console.error('❌ Database Connection Failed:', err.message);
        console.error('Host:', config.host);
        console.error('Database:', config.database);
        console.error('User:', config.user);
    });

async function closeConnection() {
    try {
        await pool.end();
        console.log('📴 Database connection closed');
    } catch (err) {
        console.error('Error closing database connection:', err);
    }
}

// Handle application termination
process.on('SIGINT', async () => {
    await closeConnection();
    process.exit(0);
});

module.exports = pool;
