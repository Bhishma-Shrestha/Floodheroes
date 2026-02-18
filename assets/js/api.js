// API Configuration
const API_BASE_URL = 'http://localhost:3000/api';

// Helper function to make API calls
async function apiCall(endpoint, method = 'GET', data = null) {
    const options = {
        method,
        headers: {
            'Content-Type': 'application/json'
        }
    };

    // Add auth token if exists
    const token = localStorage.getItem('authToken');
    if (token) {
        options.headers['Authorization'] = `Bearer ${token}`;
    }

    if (data && method !== 'GET') {
        options.body = JSON.stringify(data);
    }

    try {
        const response = await fetch(`${API_BASE_URL}${endpoint}`, options);
        const result = await response.json();
        
        if (!response.ok) {
            throw new Error(result.message || 'Request failed');
        }
        
        return result;
    } catch (error) {
        console.error('API Error:', error);
        throw error;
    }
}

// Show notification message
function showMessage(elementId, message, type = 'success') {
    const msgElement = document.getElementById(elementId);
    if (msgElement) {
        msgElement.textContent = message;
        msgElement.style.display = 'block';
        msgElement.style.color = type === 'success' ? 'green' : 'red';
        
        setTimeout(() => {
            msgElement.style.display = 'none';
        }, 5000);
    }
}

// Authentication Functions
async function handleSignup(formData) {
    try {
        const result = await apiCall('/auth/signup', 'POST', formData);
        
        if (result.success) {
            localStorage.setItem('authToken', result.token);
            localStorage.setItem('currentUser', JSON.stringify(result.user));
            return result;
        }
    } catch (error) {
        throw error;
    }
}

async function handleSignin(formData) {
    try {
        const result = await apiCall('/auth/signin', 'POST', formData);
        
        if (result.success) {
            localStorage.setItem('authToken', result.token);
            localStorage.setItem('currentUser', JSON.stringify(result.user));
            return result;
        }
    } catch (error) {
        throw error;
    }
}

function handleSignout() {
    localStorage.removeItem('authToken');
    localStorage.removeItem('currentUser');
    window.location.href = 'index.html';
}

// Check if user is logged in
function isLoggedIn() {
    return localStorage.getItem('authToken') !== null;
}

function getCurrentUser() {
    const user = localStorage.getItem('currentUser');
    return user ? JSON.parse(user) : null;
}

// Contact Form Functions
async function submitContactForm(formData) {
    try {
        const result = await apiCall('/contact/submit', 'POST', formData);
        return result;
    } catch (error) {
        throw error;
    }
}

// Alert Functions
async function getActiveAlerts(region = null) {
    try {
        const endpoint = region ? `/alerts?region=${region}` : '/alerts';
        const result = await apiCall(endpoint);
        return result.alerts || [];
    } catch (error) {
        console.error('Error fetching alerts:', error);
        return [];
    }
}

// Blog Functions
async function getBlogPosts(limit = 20, category = null) {
    try {
        let endpoint = `/blog?limit=${limit}`;
        if (category) {
            endpoint += `&category=${category}`;
        }
        const result = await apiCall(endpoint);
        return result.posts || [];
    } catch (error) {
        console.error('Error fetching blog posts:', error);
        return [];
    }
}

async function getBlogPost(slug) {
    try {
        const result = await apiCall(`/blog/${slug}`);
        return result.post;
    } catch (error) {
        console.error('Error fetching blog post:', error);
        throw error;
    }
}

// Update UI based on login status
function updateNavigation() {
    const user = getCurrentUser();
    const navItems = document.querySelector('.navbar-nav');
    
    if (!navItems) return;
    
    // Remove existing auth links
    const existingAuthLinks = navItems.querySelectorAll('.auth-link');
    existingAuthLinks.forEach(link => link.remove());
    
    if (user) {
        // User is logged in - show user name and logout
        const userLi = document.createElement('li');
        userLi.className = 'auth-link';
        userLi.innerHTML = `<a href="#"><i class="fa fa-user"></i> ${user.firstName}</a>`;
        navItems.appendChild(userLi);
        
        const logoutLi = document.createElement('li');
        logoutLi.className = 'auth-link';
        logoutLi.innerHTML = `<a href="#" onclick="handleSignout()"><i class="fa fa-sign-out"></i> Logout</a>`;
        navItems.appendChild(logoutLi);
    } else {
        // User not logged in - show sign in/up links
        const signinLi = document.createElement('li');
        signinLi.className = 'auth-link';
        signinLi.innerHTML = `<a href="sign-in.html"><i class="fa fa-sign-in"></i> Sign In</a>`;
        navItems.appendChild(signinLi);
        
        const signupLi = document.createElement('li');
        signupLi.className = 'auth-link';
        signupLi.innerHTML = `<a href="sign-up.html"><i class="fa fa-user-plus"></i> Sign Up</a>`;
        navItems.appendChild(signupLi);
    }
}

// Initialize on page load
document.addEventListener('DOMContentLoaded', () => {
    updateNavigation();
});

// Export functions for use in HTML pages
window.FloodAPI = {
    handleSignup,
    handleSignin,
    handleSignout,
    submitContactForm,
    getActiveAlerts,
    getBlogPosts,
    getBlogPost,
    isLoggedIn,
    getCurrentUser,
    showMessage
};
