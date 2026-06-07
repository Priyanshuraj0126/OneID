import { auth, db, generateSessionId, createQrSession, listenToQrSession, signInWithEmailAndPassword } from './firebase-config.js';

// Firebase configuration
// const firebaseConfig = { ... }; // REMOVED - Handled by firebase-config.js
// Initialize Firebase
// firebase.initializeApp(firebaseConfig); // REMOVED - Handled by firebase-config.js
// const auth = firebase.auth(); // REMOVED - Imported from firebase-config.js
// const db = firebase.firestore(); // REMOVED - Imported from firebase-config.js

// DOM Elements - Ensure these IDs match login.html
// Note: firebase.auth() and firebase.firestore() are not used directly.
// Instead, use 'auth' and 'db' from firebase-config.js (which are global)
// and the session functions like createQrSession, listenToQrSession.

const loginForm = document.getElementById('loginForm'); // Changed from email-signin-form
const emailInput = document.getElementById('email');
const passwordInput = document.getElementById('password');
// login.html has emailError and passwordError. We'll need a general error message div.
// Let's assume one exists or will be added: <div id="general-error-message" style="display:none; color:red;"></div>
const errorMessageContainer = document.getElementById('general-error-message'); // Needs to be added to login.html if not present

const oneIdButton = document.getElementById('oneIdButton'); // Changed from oneid-btn
const signinContainer = document.querySelector('.container'); // Main container, was signin-card
const qrSection = document.getElementById('qrSection'); // Was qr-container
const qrCodeElement = document.getElementById('qrCode'); // This is a <canvas> in login.html
const statusMessage = document.getElementById('statusMessage'); // Was status-message
// const cancelQrButton = document.getElementById('cancel-qr'); // login.html doesn't have this, commenting out for now
const createAccountButton = document.querySelector('.create-button'); // Was create-account-btn

// One ID Session ID
let currentOneIdSessionId = null; // Renamed from oneIdSessionId to avoid conflict if generateSessionId is also global

// Event Listeners
if (loginForm) {
    loginForm.addEventListener('submit', (e) => {
        e.preventDefault();
        hideError(); // Clear previous errors

        const email = emailInput.value.trim();
        const password = passwordInput.value;

        if (!email || !password) {
            showError('Please enter both email and password.');
            return;
        }

        // Use imported signInWithEmailAndPassword function with auth instance
        signInWithEmailAndPassword(auth, email, password)
            .then((userCredential) => {
                window.location.href = '/dashboard'; // server.js serves dashboard.html at /dashboard
            })
            .catch((error) => {
                const errorCode = error.code;
                if (errorCode === 'auth/user-not-found' || errorCode === 'auth/wrong-password' || errorCode === 'auth/invalid-credential') {
                    showError('Incorrect email or password. Please try again.');
                } else if (errorCode === 'auth/invalid-email') {
                    showError('Please enter a valid email address.');
                } else if (errorCode === 'auth/too-many-requests') {
                    showError('Too many unsuccessful sign-in attempts. Please try again later.');
                } else {
                    showError(`Error: ${error.message}`);
                }
                console.error("Firebase login error:", error);
            });
    });
}

if (oneIdButton) {
    console.log("OneID button found, attaching event listener");
    oneIdButton.addEventListener('click', async () => {
        console.log("OneID button clicked");
        
        if (!signinContainer) {
            console.error("Sign-in container not found");
            alert("Sign-in container not found");
            return;
        }
        
        if (!qrSection) {
            console.error("QR section not found");
            alert("QR section not found");
            return;
        }
        
        // Hide the signin container and show QR section
        console.log("Hiding signin container, showing QR section");
        signinContainer.style.display = 'none';
        qrSection.style.display = 'block';
        
        // Force visibility with !important
        qrSection.setAttribute('style', 'display: block !important; z-index: 1000; position: relative;');
        
        statusMessage.textContent = 'Initializing OneID session...';
        statusMessage.style.color = '#333';

        try {
            // Use imported generateSessionId from firebase-config.js
            console.log("Generating session ID");
            currentOneIdSessionId = generateSessionId(); 
            console.log("Session ID generated:", currentOneIdSessionId);
            
            // Use imported createQrSession from firebase-config.js
            console.log("Creating QR session in Firestore");
            await createQrSession(currentOneIdSessionId);
            console.log("QR session created successfully");

            // Generate QR code
            console.log("Generating QR code with QRious");
            if (window.QRious) {
                console.log("QRious library found");
                try {
                    const qr = new QRious({
                        element: qrCodeElement, // This is a canvas element
                        value: `${window.location.origin}/mobile?session=${currentOneIdSessionId}`, // URL for mobile.html
                        size: 200, // Adjust size as needed
                        level: 'H'
                    });
                    console.log("QR code generated successfully", qr);
                } catch (qrError) {
                    console.error("Error generating QR code:", qrError);
                    showError("Failed to generate QR code: " + qrError.message);
                    return;
                }
            } else {
                console.error("QRious library not found!");
                showError("Error: QR code library not loaded properly.");
                return;
            }
            
            statusMessage.textContent = 'Scan QR with OneID App.';

            // Use imported listenToQrSession from firebase-config.js
            console.log("Setting up Firestore listener for session:", currentOneIdSessionId);
            listenToQrSession(currentOneIdSessionId, {
                onAuthenticated: (sessionData) => {
                    statusMessage.textContent = 'Authentication successful! Redirecting...';
                    statusMessage.style.color = 'green';
                    // The sessionData should contain userDetails and did from Firestore (authSessions collection)
                    // Example: const { uid, email, displayName } = sessionData.userDetails;
                    
                    // Here, you'd typically get a custom token or handle user session.
                    // For demo, redirect to dashboard.
                    // If custom token is involved, it should be part of sessionData.
                    // For now, assuming direct redirect based on OneID auth success.
                    console.log("OneID Authenticated Data:", sessionData);

                    // Storing some info for dashboard to potentially use
                    if (sessionData.userDetails) {
                        localStorage.setItem('oneIdAuthUser', JSON.stringify(sessionData.userDetails));
                    }
                     if (sessionData.did) {
                        localStorage.setItem('oneIdUserDID', sessionData.did);
                    }

                    setTimeout(() => {
                        window.location.href = '/dashboard';
                    }, 1500);
                },
                onCancelled: () => {
                    statusMessage.textContent = 'Authentication cancelled.';
                    statusMessage.style.color = 'red';
                    // Show login form again
                    if (qrSection) qrSection.style.display = 'none';
                    if (signinContainer) signinContainer.style.display = 'block';
                },
                onExpired: () => {
                    statusMessage.textContent = 'Session expired. Please try again.';
                    statusMessage.style.color = 'red';
                     if (qrSection) qrSection.style.display = 'none';
                    if (signinContainer) signinContainer.style.display = 'block';
                },
                onPending: () => {
                    statusMessage.textContent = 'Scan QR with OneID App. Waiting for completion...';
                    statusMessage.style.color = '#333';
                },
                onError: (error) => {
                    console.error("Error listening to OneID session:", error);
                    statusMessage.textContent = 'Session error. Please try again.';
                    statusMessage.style.color = 'red';
                    if (qrSection) qrSection.style.display = 'none';
                    if (signinContainer) signinContainer.style.display = 'block';
                }
            });

        } catch (error) {
            console.error("OneID initiation error:", error);
            showError('Could not start OneID session. ' + error.message);
            if (qrSection) qrSection.style.display = 'none';
            if (signinContainer) signinContainer.style.display = 'block';
        }
    });
} else {
    console.error("OneID button not found in the DOM");
}

/*
// Cancel QR button logic - commented out as login.html doesn't have a cancel button
if (cancelQrButton) {
    cancelQrButton.addEventListener('click', () => {
        if (qrSection) qrSection.style.display = 'none';
        if (signinContainer) signinContainer.style.display = 'block';
        
        // Optionally, if you want to update Firestore that user cancelled:
        // if (currentOneIdSessionId && window.updateSessionStatus) { // Assuming updateSessionStatus function exists
        //     updateSessionStatus(currentOneIdSessionId, 'cancelled').catch(console.error);
        // }
        currentOneIdSessionId = null; // Clear current session
        // Stop listening logic if any (listenToQrSession returns an unsubscribe function from onSnapshot)
        // This needs to be handled properly if cancellation is implemented.
    });
}
*/

if (createAccountButton) {
    createAccountButton.addEventListener('click', () => {
        window.location.href = '/register.html'; // server.js should serve register.html
    });
}

// Helper functions for errors
function showError(message) {
    if (errorMessageContainer) {
        errorMessageContainer.textContent = message;
        errorMessageContainer.style.display = 'block';
    } else { // Fallback if the dedicated error div isn't there
        alert(message); // Simple alert as a fallback
        console.error("Error container not found for message:", message);
    }
     // Also log to console for debugging
    console.error("Displayed error:", message);
}

function hideError() {
    if (errorMessageContainer) {
        errorMessageContainer.style.display = 'none';
    }
}

// Ensure all functions from firebase-config.js like generateSessionId, createQrSession, listenToQrSession are globally available
// as this script assumes they are (due to firebase-config.js being loaded first via a plain script tag).
// Similarly, 'auth' and 'db' from firebase-config are expected to be global.
// QRious library is also expected to be global.

// The above comments are now outdated due to ES Module imports.
// Functions are explicitly imported, not global.

console.log("scripts.js loaded and initialized as a module.");
// Initial hide error
hideError(); 