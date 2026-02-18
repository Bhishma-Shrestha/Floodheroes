const express = require('express');
const router = express.Router();
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { body, validationResult } = require('express-validator');
const pool = require('../config/db');

// Validation middleware
const validateSignup = [
    body('firstName').trim().notEmpty().withMessage('First name is required'),
    body('lastName').trim().notEmpty().withMessage('Last name is required'),
    body('email').isEmail().withMessage('Valid email is required'),
    body('password')
        .isLength({ min: 8 })
        .withMessage('Password must be at least 8 characters')
        .matches(/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])/)
        .withMessage('Password must contain uppercase, lowercase, number, and special character')
];

const validateSignin = [
    body('email').isEmail().withMessage('Valid email is required'),
    body('password').notEmpty().withMessage('Password is required')
];

// Sign Up
router.post('/signup', validateSignup, async (req, res) => {
    try {
        // Check validation errors
        const errors = validationResult(req);
        if (!errors.isEmpty()) {
            return res.status(400).json({ 
                success: false, 
                errors: errors.array().map(e => e.msg) 
            });
        }

        const { firstName, lastName, email, password } = req.body;

        // Check if user exists
        const [existingUsers] = await pool.query(
            'SELECT UserID FROM Users WHERE Email = ?',
            [email.toLowerCase()]
        );

        if (existingUsers.length > 0) {
            return res.status(400).json({ 
                success: false, 
                message: 'Email already registered. Please sign in.' 
            });
        }

        // Hash password
        const hashedPassword = await bcrypt.hash(password, 10);

        // Insert new user
        const [result] = await pool.query(
            'INSERT INTO Users (FirstName, LastName, Email, PasswordHash) VALUES (?, ?, ?, ?)',
            [firstName, lastName, email.toLowerCase(), hashedPassword]
        );

        // Get the inserted user
        const [users] = await pool.query(
            'SELECT UserID, Email, FirstName, LastName FROM Users WHERE UserID = ?',
            [result.insertId]
        );

        const user = users[0];

        // Generate JWT token
        const token = jwt.sign(
            { userId: user.UserID, email: user.Email },
            process.env.JWT_SECRET || 'your-secret-key-change-this',
            { expiresIn: '7d' }
        );

        res.status(201).json({
            success: true,
            message: 'Account created successfully!',
            token,
            user: {
                id: user.UserID,
                firstName: user.FirstName,
                lastName: user.LastName,
                email: user.Email
            }
        });

    } catch (error) {
        console.error('Signup error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error creating account. Please try again.' 
        });
    }
});

// Sign In
router.post('/signin', validateSignin, async (req, res) => {
    try {
        const errors = validationResult(req);
        if (!errors.isEmpty()) {
            return res.status(400).json({ 
                success: false, 
                errors: errors.array().map(e => e.msg) 
            });
        }

        const { email, password } = req.body;

        // Find user
        const [users] = await pool.query(
            'SELECT UserID, FirstName, LastName, Email, PasswordHash, IsActive FROM Users WHERE Email = ?',
            [email.toLowerCase()]
        );

        if (users.length === 0) {
            return res.status(401).json({ 
                success: false, 
                message: 'Account not found. Please sign up.' 
            });
        }

        const user = users[0];

        if (!user.IsActive) {
            return res.status(401).json({ 
                success: false, 
                message: 'Account is inactive. Please contact support.' 
            });
        }

        // Verify password
        const isValidPassword = await bcrypt.compare(password, user.PasswordHash);
        
        if (!isValidPassword) {
            return res.status(401).json({ 
                success: false, 
                message: 'Incorrect password.' 
            });
        }

        // Update last login
        await pool.query(
            'UPDATE Users SET LastLogin = NOW() WHERE Email = ?',
            [email.toLowerCase()]
        );

        // Generate JWT token
        const token = jwt.sign(
            { userId: user.UserID, email: user.Email },
            process.env.JWT_SECRET || 'your-secret-key-change-this',
            { expiresIn: '7d' }
        );

        res.json({
            success: true,
            message: 'Signed in successfully!',
            token,
            user: {
                id: user.UserID,
                firstName: user.FirstName,
                lastName: user.LastName,
                email: user.Email
            }
        });

    } catch (error) {
        console.error('Signin error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error signing in. Please try again.' 
        });
    }
});

// Verify Token (check if user is authenticated)
router.get('/verify', async (req, res) => {
    try {
        const token = req.headers.authorization?.split(' ')[1];
        
        if (!token) {
            return res.status(401).json({ 
                success: false, 
                message: 'No token provided' 
            });
        }

        const decoded = jwt.verify(token, process.env.JWT_SECRET || 'your-secret-key-change-this');

        const [users] = await pool.query(
            'SELECT UserID, FirstName, LastName, Email FROM Users WHERE UserID = ? AND IsActive = 1',
            [decoded.userId]
        );

        if (users.length === 0) {
            return res.status(401).json({ 
                success: false, 
                message: 'Invalid token' 
            });
        }

        const user = users[0];
        res.json({
            success: true,
            user: {
                id: user.UserID,
                firstName: user.FirstName,
                lastName: user.LastName,
                email: user.Email
            }
        });

    } catch (error) {
        res.status(401).json({ 
            success: false, 
            message: 'Invalid or expired token' 
        });
    }
});

module.exports = router;
