import { auth, db, generateSessionId, createQrSession, listenToQrSession, setDoc, doc, serverTimestamp } from './firebase-config.js';
// Amazon Clone with OneID Integration - Registration Script

document.addEventListener('DOMContentLoaded', function() {
    // DOM Elements
    const registerForm = document.getElementById('register-form');
    const nameInput = document.getElementById('name');
    const emailInput = document.getElementById('email');
    const passwordInput = document.getElementById('password');
    const passwordCheckInput = document.getElementById('password-check');
    const nameError = document.getElementById('name-error');
    const emailError = document.getElementById('email-error');
    const passwordError = document.getElementById('password-error');
    const passwordCheckError = document.getElementById('password-check-error');
    const oneIdRegisterButton = document.getElementById('oneid-register');
    const qrContainer = document.getElementById('qr-container');
    const statusMessage = document.getElementById('status-message');
    const qrCodeElement = document.getElementById('qrcode');
    const cancelQrButton = document.getElementById('cancel-qr');
    const standardRegisterContainer = document.getElementById('standard-register');
    
    let currentOneIdSessionId = null;

    // Ensure Firebase services are available (globally from firebase-config.js)
    if (typeof auth === 'undefined' || typeof db === 'undefined') {
        console.error('Firebase auth or db is not available from firebase-config.js');
        if(standardRegisterContainer) standardRegisterContainer.innerHTML = '<p style="color:red;">Error: Registration service is critically unavailable.</p>';
        return;
    }

    // Helper to show general errors (you might need to add a div for this in register.html)
    function showGeneralError(message) {
        const generalErrorDiv = document.getElementById('general-register-error'); // Assuming this div exists in register.html
        if (generalErrorDiv) { generalErrorDiv.textContent = message; generalErrorDiv.style.display = 'block'; } 
        else { alert(message); } 
        console.error(message);
    }
    function hideGeneralError() { 
        const generalErrorDiv = document.getElementById('general-register-error');
        if (generalErrorDiv) generalErrorDiv.style.display = 'none'; 
    }

    // Validation functions
    function validateEmail(email) {
        const re = /^(([^<>()[\]\\.,;:\s@\"]+(\.[^<>()[\]\\.,;:\s@\"]+)*)|(\".+\"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$/;
        return re.test(String(email).toLowerCase());
    }
    
    function showError(element, message) {
        if(element) { element.textContent = message; element.style.display = 'block'; }
    }
    
    function hideError(element) {
        if(element) { element.style.display = 'none'; }
    }
    
    // Event listeners for standard registration form
    registerForm.addEventListener('submit', function(e) {
        e.preventDefault();
        hideGeneralError();
        hideError(nameError); hideError(emailError); hideError(passwordError); hideError(passwordCheckError);
        let isValid = true;
        
        // Validate name
        if (!nameInput.value.trim()) {
            showError(nameError, 'Enter your name');
            isValid = false;
        }
        
        // Validate email
        if (!emailInput.value.trim()) {
            showError(emailError, 'Enter your email');
            isValid = false;
        } else if (!validateEmail(emailInput.value.trim())) {
            showError(emailError, 'Enter a valid email address');
            isValid = false;
        }
        
        // Validate password
        if (!passwordInput.value) {
            showError(passwordError, 'Enter your password');
            isValid = false;
        } else if (passwordInput.value.length < 6) {
            showError(passwordError, 'Password must be at least 6 characters');
            isValid = false;
        }
        
        // Validate password confirmation
        if (passwordInput.value !== passwordCheckInput.value) {
            showError(passwordCheckError, 'Passwords do not match');
            isValid = false;
        }
        
        if (isValid) {
            const email = emailInput.value.trim();
            const password = passwordInput.value;
            const name = nameInput.value.trim();

            auth.createUserWithEmailAndPassword(email, password)
                .then((userCredential) => {
                    const user = userCredential.user;
                    console.log('Firebase user created:', user.uid);
                    // Update profile (displayName is handled by Firebase Auth)
                    return user.updateProfile({
                        displayName: name
                    }).then(() => {
                        // Store user in Firestore 'users' collection using v9 syntax
                        const userDocRef = doc(db, 'users', user.uid);
                        return setDoc(userDocRef, {
                            uid: user.uid,
                            email: user.email,
                            displayName: name,
                            createdAt: serverTimestamp() // Use imported serverTimestamp
                        }, { merge: true });
                    });
                })
                .then(() => {
                    alert('Account created successfully! Please sign in.');
                    window.location.href = '/'; // Redirect to login page
                })
                .catch((error) => {
                    console.error('Firebase registration error:', error);
                    if (error.code === 'auth/email-already-in-use') {
                        showError(emailError, 'This email address is already in use.');
                    } else if (error.code === 'auth/weak-password') {
                        showError(passwordError, 'Password is too weak.');
                    } else {
                        showGeneralError(`Registration failed: ${error.message}`);
                    }
                });
        }
    });
    
    // OneID registration button
    if (oneIdRegisterButton) {
        oneIdRegisterButton.addEventListener('click', async () => {
            // Ensure OneID session functions from firebase-config.js are available
            if (typeof generateSessionId !== 'function' || 
                typeof createQrSession !== 'function' || 
                typeof listenToQrSession !== 'function') {
                showGeneralError('OneID service is currently unavailable. Please try standard registration.');
                console.error('OneID session functions not found from firebase-config.js');
                return;
            }

            if (!standardRegisterContainer || !qrContainer || !qrCodeElement || !statusMessage) {
                console.error('OneID Registration UI elements not found.');
                showGeneralError('OneID registration UI is currently unavailable.');
                return;
            }
            standardRegisterContainer.style.display = 'none';
            qrContainer.style.display = 'block';
            statusMessage.textContent = 'Initializing OneID session...';
            statusMessage.style.color = '#333'; // Reset color
            qrCodeElement.innerHTML = ''; // Clear previous QR
            hideGeneralError();

            try {
                currentOneIdSessionId = generateSessionId(); 
                await createQrSession(currentOneIdSessionId); 
                
                const qrUrl = `${window.location.origin}/mobile?session=${currentOneIdSessionId}`;
                new QRCode(qrCodeElement, { 
                    text: qrUrl,
                    width: 200, height: 200, colorDark: '#000000', colorLight: '#ffffff', correctLevel: QRCode.CorrectLevel.H
                });
                statusMessage.textContent = 'Scan QR with OneID App to connect your identity.';

                listenToQrSession(currentOneIdSessionId, {
                    onAuthenticated: (sessionData) => {
                        statusMessage.textContent = 'OneID authentication successful! Finalizing account setup...';
                        statusMessage.style.color = 'green';
                        
                        localStorage.setItem('oneIdUserDetails', JSON.stringify(sessionData.userDetails));
                        if (sessionData.did) localStorage.setItem('oneIdUserDID', sessionData.did);

                        // Here, you might want to explicitly create/update a user record in your Firestore `users` collection
                        // using sessionData.userDetails and sessionData.did, if it doesn't exist.
                        // For simplicity, we are assuming the dashboard will handle display based on localStorage.
                        // A robust implementation would ensure the user is properly represented in the backend.
                        console.log("OneID Authenticated Data (for registration/linking):\n", sessionData);
                        
                        // Example: Save/Update user in Firestore based on OneID DID
                        if (sessionData.did && sessionData.userDetails) {
                            const userDocRef = doc(db, 'users', sessionData.did); // Using DID as document ID for OneID users
                            setDoc(userDocRef, {
                                ...sessionData.userDetails,
                                did: sessionData.did,
                                provider: 'oneid',
                                lastLoginAt: serverTimestamp() // Use imported serverTimestamp
                            }, { merge: true })
                                .then(() => console.log('User profile saved/updated in Firestore based on OneID.'))
                                .catch(err => console.error('Error saving OneID user to Firestore:', err));
                        }

                        setTimeout(() => { window.location.href = '/dashboard'; }, 1500);
                    },
                    onCancelled: () => {
                        statusMessage.textContent = 'OneID connection cancelled.';
                        statusMessage.style.color = 'red';
                        if (qrContainer) qrContainer.style.display = 'none';
                        if (standardRegisterContainer) standardRegisterContainer.style.display = 'block';
                    },
                    onExpired: () => {
                        statusMessage.textContent = 'Session expired. Please try again.';
                        statusMessage.style.color = 'red';
                        if (qrContainer) qrContainer.style.display = 'none';
                        if (standardRegisterContainer) standardRegisterContainer.style.display = 'block';
                    },
                    onPending: () => {
                        statusMessage.textContent = 'Scan QR with OneID App. Waiting for completion...';
                    },
                    onError: (error) => {
                        console.error("Error listening to OneID session:", error);
                        statusMessage.textContent = 'Session error: ' + error.message + '. Please try again.';
                        statusMessage.style.color = 'red';
                        if (qrContainer) qrContainer.style.display = 'none';
                        if (standardRegisterContainer) standardRegisterContainer.style.display = 'block';
                    }
                });
            } catch (error) {
                console.error("OneID initiation error for registration:", error);
                showGeneralError('Could not start OneID connection: ' + error.message);
                if (qrContainer) qrContainer.style.display = 'none';
                if (standardRegisterContainer) standardRegisterContainer.style.display = 'block';
            }
        });
    }

    if (cancelQrButton) {
        cancelQrButton.addEventListener('click', function() {
            if (qrContainer) qrContainer.style.display = 'none';
            if (standardRegisterContainer) standardRegisterContainer.style.display = 'block';
            if (qrCodeElement) qrCodeElement.innerHTML = '';
            if(statusMessage) statusMessage.textContent = 'Generating QR code...'; 
            // Optionally, if currentOneIdSessionId is known, try to update its status to 'cancelled' in Firestore.
            // However, listenToQrSession in firebase-config.js already has an onCancelled callback for UI.
        });
    }

    // Input validation on keyup
    nameInput.addEventListener('keyup', function() {
        if (nameInput.value.trim()) {
            hideError(nameError);
        }
    });
    
    emailInput.addEventListener('keyup', function() {
        if (validateEmail(emailInput.value.trim()) || !emailInput.value.trim()) {
            hideError(emailError);
        }
    });
    
    passwordInput.addEventListener('keyup', function() {
        if (passwordInput.value.length >= 6 || !passwordInput.value) {
            hideError(passwordError);
        }
        
        if (passwordInput.value === passwordCheckInput.value) {
            hideError(passwordCheckError);
        }
    });
    
    passwordCheckInput.addEventListener('keyup', function() {
        if (passwordInput.value === passwordCheckInput.value) {
            hideError(passwordCheckError);
        }
    });

    console.log('register.js loaded and initialized as a module.');
});

// The global function is no longer used
/*
// Simulate QR registration process
function simulateQrRegistration() {
    const statusMessage = document.getElementById('status-message');
    
    // This simulates the registration process via QR code
    setTimeout(() => {
        statusMessage.textContent = 'Waiting for you to scan...';
        
        setTimeout(() => {
            statusMessage.textContent = 'QR code scanned! Creating account...';
            
            setTimeout(() => {
                statusMessage.textContent = 'Registration successful!';
                
                setTimeout(() => {
                    alert('OneID registration successful! Redirecting to dashboard...');
                    // Redirect to dashboard after alert is dismissed
                    window.location.href = 'dashboard.html';
                }, 1500);
            }, 2000);
        }, 3000);
    }, 1000);
}
*/ 