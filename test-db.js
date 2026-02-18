// Database Connection Test Script
// Run this to verify your database connection works
// Usage: node test-db.js

require('dotenv').config();
const sql = require('mssql');

const useWindowsAuth = process.env.DB_USE_WINDOWS_AUTH === 'true';

const config = {
    server: process.env.DB_SERVER || 'localhost',
    database: process.env.DB_DATABASE || 'FloodHeroesDB',
    options: {
        encrypt: process.env.DB_ENCRYPT === 'true',
        trustServerCertificate: process.env.DB_TRUST_SERVER_CERTIFICATE === 'true',
        enableArithAbort: true,
        trustedConnection: useWindowsAuth,
        instanceName: process.env.DB_INSTANCE_NAME || undefined
    }
};

// Add port only if specified
if (process.env.DB_PORT) {
    config.port = parseInt(process.env.DB_PORT);
}

// Only add user/password if NOT using Windows Authentication
if (!useWindowsAuth) {
    config.user = process.env.DB_USER || 'sa';
    config.password = process.env.DB_PASSWORD;
}

async function testConnection() {
    console.log('🔍 Testing MS SQL Server Connection...\n');
    console.log('Configuration:');
    console.log(`  Server: ${config.server}`);
    console.log(`  Database: ${config.database}`);
    console.log(`  Authentication: ${useWindowsAuth ? 'Windows Authentication' : 'SQL Server Authentication'}`);
    if (!useWindowsAuth) {
        console.log(`  User: ${config.user}`);
    }
    if (config.port) {
        console.log(`  Port: ${config.port}`);
    }
    console.log();

    try {
        console.log('⏳ Connecting to database...');
        const pool = await sql.connect(config);
        console.log('✅ Connected successfully!\n');

        // Test query
        console.log('⏳ Running test query...');
        const result = await pool.request().query('SELECT @@VERSION as Version');
        console.log('✅ Query executed successfully!\n');
        console.log('SQL Server Version:');
        console.log(result.recordset[0].Version);
        console.log('\n');

        // Check if database exists
        console.log('⏳ Checking database tables...');
        const tables = await pool.request().query(`
            SELECT TABLE_NAME 
            FROM INFORMATION_SCHEMA.TABLES 
            WHERE TABLE_TYPE = 'BASE TABLE'
            ORDER BY TABLE_NAME
        `);

        if (tables.recordset.length === 0) {
            console.log('⚠️  No tables found in database!');
            console.log('📝 Please run the database\\schema.sql script to create tables.\n');
        } else {
            console.log('✅ Found tables:');
            tables.recordset.forEach(table => {
                console.log(`   - ${table.TABLE_NAME}`);
            });
            console.log('\n');

            // Check sample data
            console.log('⏳ Checking sample data...');
            const userCount = await pool.request().query('SELECT COUNT(*) as Count FROM Users');
            const alertCount = await pool.request().query('SELECT COUNT(*) as Count FROM FloodAlerts');
            const contactCount = await pool.request().query('SELECT COUNT(*) as Count FROM ContactMessages');

            console.log('✅ Data counts:');
            console.log(`   Users: ${userCount.recordset[0].Count}`);
            console.log(`   Flood Alerts: ${alertCount.recordset[0].Count}`);
            console.log(`   Contact Messages: ${contactCount.recordset[0].Count}`);
        }

        await pool.close();
        console.log('\n✅ All tests passed! Database is ready.\n');
        console.log('🚀 You can now start the server with: npm start\n');

    } catch (err) {
        console.error('\n❌ Connection Error:\n');
        console.error(`Error: ${err.message}\n`);
        
        console.log('💡 Troubleshooting tips:');
        console.log('1. Make sure SQL Server is running');
        console.log('2. Verify credentials in .env file');
        console.log('3. Check if database exists (run schema.sql)');
        console.log('4. Enable TCP/IP in SQL Server Configuration Manager');
        console.log('5. Check firewall allows port 1433');
        console.log('6. For SQLEXPRESS, use: localhost\\SQLEXPRESS\n');
        
        process.exit(1);
    }
}

testConnection();
