const express = require('express');
const router = express.Router();
const { body, validationResult } = require('express-validator');
const pool = require('../config/db');

// Validation middleware
const validateContact = [
    body('name').trim().notEmpty().withMessage('Name is required'),
    body('email').isEmail().withMessage('Valid email is required'),
    body('subject').trim().notEmpty().withMessage('Subject is required'),
    body('message').trim().notEmpty().withMessage('Message is required')
];

// Submit Contact Form
router.post('/submit', validateContact, async (req, res) => {
    try {
        const errors = validationResult(req);
        if (!errors.isEmpty()) {
            return res.status(400).json({ 
                success: false, 
                errors: errors.array().map(e => e.msg) 
            });
        }

        const { name, email, subject, message } = req.body;

        // Insert contact message
        const [result] = await pool.query(
            'INSERT INTO ContactMessages (Name, Email, Subject, Message) VALUES (?, ?, ?, ?)',
            [name, email, subject, message]
        );

        res.status(201).json({
            success: true,
            message: 'Thank you! Your message has been sent successfully.',
            data: {
                messageId: result.insertId,
                createdAt: new Date()
            }
        });

    } catch (error) {
        console.error('Contact form error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error sending message. Please try again.' 
        });
    }
});

// Get all contact messages (Admin endpoint - add authentication in production)
router.get('/messages', async (req, res) => {
    try {
        const limit = parseInt(req.query.limit) || 50;

        const [messages] = await pool.query(
            'SELECT MessageID, Name, Email, Subject, Message, CreatedAt, IsRead FROM ContactMessages ORDER BY CreatedAt DESC LIMIT ?',
            [limit]
        );

        res.json({
            success: true,
            count: messages.length,
            messages: messages
        });

    } catch (error) {
        console.error('Get messages error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error retrieving messages' 
        });
    }
});

// Mark message as read (Admin endpoint)
router.patch('/messages/:id/read', async (req, res) => {
    try {
        const messageId = parseInt(req.params.id);
        const pool = await getConnection();

        await pool.request()
            .input('messageId', sql.Int, messageId)
            .query(`
                UPDATE ContactMessages 
                SET IsRead = 1 
                WHERE MessageID = @messageId
            `);

        res.json({
            success: true,
            message: 'Message marked as read'
        });

    } catch (error) {
        console.error('Mark read error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error updating message' 
        });
    }
});

module.exports = router;
