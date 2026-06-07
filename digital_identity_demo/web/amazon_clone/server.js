// Amazon Clone with OneID Authentication - Server
const express = require('express');
const http = require('http');
const path = require('path');
const ip = require('ip');
const fs = require('fs');

const app = express();
const port = 8000;

// Sample user data for OneID users
const oneIdUsers = {
    'did:oneid:alice': {
        name: 'Alice Smith',
        email: 'alice@example.com',
        phone: '+91 98765 43210',
        address: '123 Main St, Mumbai, India',
        dateOfBirth: '15/04/1990',
        gender: 'Female'
    },
    'did:oneid:bob': {
        name: 'Bob Johnson',
        email: 'bob@example.com',
        phone: '+91 87654 32109',
        address: '456 Park Ave, Delhi, India',
        dateOfBirth: '22/07/1985',
        gender: 'Male'
    },
    'did:oneid:charlie': {
        name: 'Charlie Brown',
        email: 'charlie@example.com',
        phone: '+91 76543 21098',
        address: '789 Ring Rd, Bangalore, India',
        dateOfBirth: '10/11/1992',
        gender: 'Male'
    },
    'did:oneid:priyanshu': {
        name: 'Priyanshu Raj',
        email: 'priyanshuraj0126@gmail.com',
        phone: '7209881352',
        address: 'Loni Kalbhor, Pune - 412207',
        dateOfBirth: '01/01/1995',
        gender: 'Male'
    }
};

// Middleware for parsing JSON and serving static files
app.use(express.json());
app.use(express.static(path.join(__dirname)));

// Endpoint to get user information by DID
app.get('/api/get-user-info', (req, res) => {
    const did = req.query.did;
    
    if (!did) {
        return res.json({
            success: false,
            message: 'Missing DID parameter'
        });
    }
    
    if (!oneIdUsers[did]) {
        return res.json({
            success: false,
            message: 'User not found'
        });
    }
    
    res.json({
        success: true,
        user: oneIdUsers[did]
    });
});

// Serve the login page
app.get('/', (req, res) => {
    res.sendFile(path.join(__dirname, 'login.html'));
});

// Serve the dashboard page
app.get('/dashboard', (req, res) => {
    res.sendFile(path.join(__dirname, 'dashboard.html'));
});

// Serve the mobile authentication page
app.get('/mobile', (req, res) => {
    res.sendFile(path.join(__dirname, 'mobile.html'));
});

// Serve the demo presentation page
app.get('/demo', (req, res) => {
    res.sendFile(path.join(__dirname, 'demo_presentation.html'));
});

// Start the server
const server = http.createServer(app);
server.listen(port, () => {
    console.log(`Server running at http://localhost:${port}`);
    console.log(`Local IP: http://${ip.address()}:${port}`);
    console.log('Use the above local IP address for scanning QR codes from mobile devices on the same network');
}); 