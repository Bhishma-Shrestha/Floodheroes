const express = require('express');
const router = express.Router();
const pool = require('../config/db');

// Get all active alerts
router.get('/', async (req, res) => {
    try {
        const region = req.query.region || null;

        let query = `
            SELECT AlertID, Title, Description, Region, Severity, AlertType, StartDate, EndDate, CreatedAt
            FROM FloodAlerts
            WHERE IsActive = 1 
                AND StartDate <= NOW()
                AND (EndDate IS NULL OR EndDate >= NOW())
        `;
        const params = [];
        
        if (region) {
            query += ' AND Region = ?';
            params.push(region);
        }
        
        query += ' ORDER BY FIELD(Severity, "Critical", "High", "Medium", "Low"), CreatedAt DESC';

        const [alerts] = await pool.query(query, params);

        res.json({
            success: true,
            count: alerts.length,
            alerts: alerts
        });

    } catch (error) {
        console.error('Get alerts error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error retrieving alerts' 
        });
    }
});

// Get alert by ID
router.get('/:id', async (req, res) => {
    try {
        const alertId = parseInt(req.params.id);

        const [alerts] = await pool.query(
            `SELECT AlertID, Title, Description, Region, Severity, AlertType, IsActive, StartDate, EndDate, CreatedAt
             FROM FloodAlerts WHERE AlertID = ?`,
            [alertId]
        );

        if (alerts.length === 0) {
            return res.status(404).json({ 
                success: false, 
                message: 'Alert not found' 
            });
        }

        res.json({
            success: true,
            alert: alerts[0]
        });

    } catch (error) {
        console.error('Get alert error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error retrieving alert' 
        });
    }
});

// Create new alert (Admin endpoint - add authentication in production)
router.post('/', async (req, res) => {
    try {
        const { title, description, region, severity, alertType, endDate } = req.body;

        const [result] = await pool.query(
            `INSERT INTO FloodAlerts (Title, Description, Region, Severity, AlertType, EndDate)
             VALUES (?, ?, ?, ?, ?, ?)`,
            [title, description, region, severity, alertType, endDate || null]
        );

        const [newAlert] = await pool.query(
            'SELECT AlertID, CreatedAt FROM FloodAlerts WHERE AlertID = ?',
            [result.insertId]
        );

        res.status(201).json({
            success: true,
            message: 'Alert created successfully',
            alert: newAlert[0]
        });

    } catch (error) {
        console.error('Create alert error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error creating alert' 
        });
    }
});

// Update alert
router.put('/:id', async (req, res) => {
    try {
        const alertId = parseInt(req.params.id);
        const { title, description, region, severity, alertType, isActive, endDate } = req.body;

        await pool.query(
            `UPDATE FloodAlerts
             SET Title = ?, Description = ?, Region = ?, Severity = ?, AlertType = ?, IsActive = ?, EndDate = ?, UpdatedAt = NOW()
             WHERE AlertID = ?`,
            [title, description, region, severity, alertType, isActive, endDate || null, alertId]
        );

        res.json({
            success: true,
            message: 'Alert updated successfully'
        });

    } catch (error) {
        console.error('Update alert error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error updating alert' 
        });
    }
});

// Delete alert
router.delete('/:id', async (req, res) => {
    try {
        const alertId = parseInt(req.params.id);

        await pool.query('DELETE FROM FloodAlerts WHERE AlertID = ?', [alertId]);

        res.json({
            success: true,
            message: 'Alert deleted successfully'
        });

    } catch (error) {
        console.error('Delete alert error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error deleting alert' 
        });
    }
});

module.exports = router;
