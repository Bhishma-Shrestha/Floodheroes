const express = require('express');
const cors = require('cors');
const path = require('path');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Serve static files (your HTML, CSS, JS)
app.use(express.static(__dirname));

// Import routes
const authRoutes = require('./routes/auth');
const contactRoutes = require('./routes/contact');
const alertRoutes = require('./routes/alerts');
const blogRoutes = require('./routes/blog');

// API Routes
app.use('/api/auth', authRoutes);
app.use('/api/contact', contactRoutes);
app.use('/api/alerts', alertRoutes);
app.use('/api/blog', blogRoutes);

// Health check endpoint
app.get('/api/health', (req, res) => {
    res.json({ 
        status: 'ok', 
        message: 'Flood Heroes API is running',
        timestamp: new Date().toISOString()
    });
});

// Serve HTML files for all other routes
app.get('*', (req, res) => {
    if (!req.path.startsWith('/api')) {
        const file = req.path === '/' ? 'index.html' : req.path;
        res.sendFile(path.join(__dirname, file), (err) => {
            if (err) {
                res.status(404).sendFile(path.join(__dirname, 'index.html'));
            }
        });
    } else {
        res.status(404).json({ error: 'API endpoint not found' });
    }
});

// Error handling middleware
app.use((err, req, res, next) => {
    console.error(err.stack);
    res.status(500).json({ 
        error: 'Something went wrong!',
        message: process.env.NODE_ENV === 'development' ? err.message : undefined
    });
});

// Start server
app.listen(PORT, () => {
    console.log(`🚀 Flood Heroes server running on http://localhost:${PORT}`);
    console.log(`📊 API available at http://localhost:${PORT}/api`);
    console.log(`💾 Environment: ${process.env.NODE_ENV || 'development'}`);
});
