const mysql = require('mysql2/promise');
require('dotenv').config();

async function testConnection() {
    console.log('🔍 Testing MySQL Database Connection...\n');
    
    const config = {
        host: process.env.DB_HOST || 'localhost',
        port: parseInt(process.env.DB_PORT) || 3306,
        user: process.env.DB_USER || 'root',
        password: process.env.DB_PASSWORD || '',
        database: process.env.DB_DATABASE || 'FloodHeroesDB'
    };
    
    console.log('📋 Configuration:');
    console.log('   Host:', config.host);
    console.log('   Port:', config.port);
    console.log('   User:', config.user);
    console.log('   Database:', config.database);
    console.log('   Password:', config.password ? '***set***' : '(empty)');
    console.log('');

    try {
        // Test basic MySQL connection (without database)
        console.log('1️⃣ Testing MySQL server connection...');
        const connection = await mysql.createConnection({
            host: config.host,
            port: config.port,
            user: config.user,
            password: config.password
        });
        console.log('   ✅ Connected to MySQL server!\n');

        // Check if database exists
        console.log('2️⃣ Checking if database exists...');
        const [databases] = await connection.query(
            'SHOW DATABASES LIKE ?',
            [config.database]
        );
        
        if (databases.length === 0) {
            console.log('   ⚠️  Database "' + config.database + '" does NOT exist');
            console.log('   📝 Run this command to create it:');
            console.log('   mysql -u root -p < database/schema-mysql.sql\n');
            await connection.end();
            return;
        }
        console.log('   ✅ Database "' + config.database + '" exists!\n');

        // Connect to the specific database
        console.log('3️⃣ Connecting to database...');
        await connection.query('USE ' + config.database);
        console.log('   ✅ Connected to database!\n');

        // Check tables
        console.log('4️⃣ Checking tables...');
        const [tables] = await connection.query('SHOW TABLES');
        
        if (tables.length === 0) {
            console.log('   ⚠️  No tables found in database');
            console.log('   📝 Run the schema file to create tables:');
            console.log('   mysql -u root -p ' + config.database + ' < database/schema-mysql.sql\n');
        } else {
            console.log('   ✅ Found ' + tables.length + ' tables:');
            tables.forEach(table => {
                const tableName = Object.values(table)[0];
                console.log('      - ' + tableName);
            });
            console.log('');

            // Test Users table
            console.log('5️⃣ Testing Users table...');
            const [users] = await connection.query('SELECT COUNT(*) as count FROM Users');
            console.log('   ✅ Users table has ' + users[0].count + ' records\n');

            // Test FloodAlerts table
            console.log('6️⃣ Testing FloodAlerts table...');
            const [alerts] = await connection.query('SELECT COUNT(*) as count FROM FloodAlerts');
            console.log('   ✅ FloodAlerts table has ' + alerts[0].count + ' records\n');
        }

        await connection.end();
        
        console.log('🎉 SUCCESS! MySQL connection is working perfectly!');
        console.log('✅ You can now start the server with: npm start\n');

    } catch (error) {
        console.error('❌ CONNECTION FAILED!\n');
        console.error('Error:', error.message);
        console.error('Code:', error.code);
        console.error('');

        if (error.code === 'ECONNREFUSED') {
            console.error('💡 MySQL server is not running!');
            console.error('   Solutions:');
            console.error('   1. Install MySQL: https://dev.mysql.com/downloads/mysql/');
            console.error('   2. OR install XAMPP: https://www.apachefriends.org/');
            console.error('   3. Start MySQL service: net start MySQL80');
            console.error('');
        } else if (error.code === 'ER_ACCESS_DENIED_ERROR') {
            console.error('💡 Wrong username or password!');
            console.error('   Solutions:');
            console.error('   1. Check your .env file');
            console.error('   2. Update DB_PASSWORD with correct password');
            console.error('   3. Try: mysql -u root -p  (to test login)');
            console.error('');
        } else if (error.code === 'ENOTFOUND') {
            console.error('💡 Cannot find MySQL host!');
            console.error('   Solutions:');
            console.error('   1. Check DB_HOST in .env (should be localhost)');
            console.error('   2. Make sure MySQL is installed');
            console.error('');
        }

        process.exit(1);
    }
}

testConnection();
