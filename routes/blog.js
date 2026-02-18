const express = require('express');
const router = express.Router();
const { getConnection, sql } = require('../config/db');

// Get all published blog posts
router.get('/', async (req, res) => {
    try {
        const pool = await getConnection();
        const limit = parseInt(req.query.limit) || 20;
        const category = req.query.category || null;

        let query = `
            SELECT TOP (@limit)
                PostID, Title, Slug, Excerpt, FeaturedImage,
                Category, Tags, ViewCount, PublishedAt,
                u.FirstName + ' ' + u.LastName as AuthorName
            FROM BlogPosts bp
            LEFT JOIN Users u ON bp.AuthorID = u.UserID
            WHERE IsPublished = 1
        `;

        if (category) {
            query += ' AND Category = @category';
        }

        query += ' ORDER BY PublishedAt DESC';

        const request = pool.request()
            .input('limit', sql.Int, limit);
        
        if (category) {
            request.input('category', sql.NVarChar, category);
        }

        const result = await request.query(query);

        res.json({
            success: true,
            count: result.recordset.length,
            posts: result.recordset
        });

    } catch (error) {
        console.error('Get blog posts error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error retrieving blog posts' 
        });
    }
});

// Get single blog post by slug
router.get('/:slug', async (req, res) => {
    try {
        const { slug } = req.params;
        const pool = await getConnection();

        // Get post
        const result = await pool.request()
            .input('slug', sql.NVarChar, slug)
            .query(`
                SELECT 
                    bp.PostID, bp.Title, bp.Slug, bp.Content, bp.Excerpt,
                    bp.FeaturedImage, bp.Category, bp.Tags, bp.ViewCount,
                    bp.PublishedAt, bp.CreatedAt,
                    u.FirstName + ' ' + u.LastName as AuthorName,
                    u.Email as AuthorEmail
                FROM BlogPosts bp
                LEFT JOIN Users u ON bp.AuthorID = u.UserID
                WHERE bp.Slug = @slug AND bp.IsPublished = 1
            `);

        if (result.recordset.length === 0) {
            return res.status(404).json({ 
                success: false, 
                message: 'Blog post not found' 
            });
        }

        // Increment view count
        await pool.request()
            .input('slug', sql.NVarChar, slug)
            .query('UPDATE BlogPosts SET ViewCount = ViewCount + 1 WHERE Slug = @slug');

        res.json({
            success: true,
            post: result.recordset[0]
        });

    } catch (error) {
        console.error('Get blog post error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error retrieving blog post' 
        });
    }
});

// Create new blog post (Admin endpoint - add authentication)
router.post('/', async (req, res) => {
    try {
        const { 
            title, slug, content, excerpt, featuredImage, 
            authorId, category, tags, isPublished 
        } = req.body;

        const pool = await getConnection();

        const result = await pool.request()
            .input('title', sql.NVarChar, title)
            .input('slug', sql.NVarChar, slug)
            .input('content', sql.NVarChar, content)
            .input('excerpt', sql.NVarChar, excerpt || null)
            .input('featuredImage', sql.NVarChar, featuredImage || null)
            .input('authorId', sql.Int, authorId || null)
            .input('category', sql.NVarChar, category || null)
            .input('tags', sql.NVarChar, tags || null)
            .input('isPublished', sql.Bit, isPublished || 0)
            .input('publishedAt', sql.DateTime2, isPublished ? new Date() : null)
            .query(`
                INSERT INTO BlogPosts 
                (Title, Slug, Content, Excerpt, FeaturedImage, AuthorID, 
                 Category, Tags, IsPublished, PublishedAt)
                OUTPUT INSERTED.PostID, INSERTED.CreatedAt
                VALUES 
                (@title, @slug, @content, @excerpt, @featuredImage, @authorId,
                 @category, @tags, @isPublished, @publishedAt)
            `);

        res.status(201).json({
            success: true,
            message: 'Blog post created successfully',
            post: result.recordset[0]
        });

    } catch (error) {
        console.error('Create blog post error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error creating blog post' 
        });
    }
});

// Get blog categories
router.get('/meta/categories', async (req, res) => {
    try {
        const pool = await getConnection();

        const result = await pool.request().query(`
            SELECT DISTINCT Category, COUNT(*) as Count
            FROM BlogPosts
            WHERE IsPublished = 1 AND Category IS NOT NULL
            GROUP BY Category
            ORDER BY Count DESC
        `);

        res.json({
            success: true,
            categories: result.recordset
        });

    } catch (error) {
        console.error('Get categories error:', error);
        res.status(500).json({ 
            success: false, 
            message: 'Error retrieving categories' 
        });
    }
});

module.exports = router;
