import { updateSessionOnScan } from './firebase-config.js';

// Mobile demo page script for OneID authentication
document.addEventListener('DOMContentLoaded', function() {
    // DOM Elements
    const didSelector = document.getElementById('didSelector');
    const signButton = document.getElementById('signButton');
    const authenticateButton = document.getElementById('authenticateButton');
    const backButton = document.getElementById('backButton');
    const statusMessage = document.getElementById('statusMessage');
    const userInfoSection = document.getElementById('userInfoSection');
    const sessionIdElement = document.getElementById('sessionId');
    
    // User info elements
    const userNameEl = document.getElementById('userName'); // Renamed to avoid conflict with global userName if any
    const userEmailEl = document.getElementById('userEmail');
    const userPhoneEl = document.getElementById('userPhone');
    const userAddressEl = document.getElementById('userAddress');
    const userDobEl = document.getElementById('userDob');
    const userGenderEl = document.getElementById('userGender');
    
    // Get URL parameters
    const urlParams = new URLSearchParams(window.location.search);
    const sessionId = urlParams.get('session') || '';
    const automatic = urlParams.get('automatic') === 'true';
    
    // Default identity for demo
    const defaultIdentity = 'did:oneid:priyanshu'; // Example default
    
    // Display session ID if available
    if (sessionId) {
        sessionIdElement.textContent = sessionId;
    } else {
        showStatus('Error: Session ID is missing. Please scan the QR code again.', 'error');
        // Disable buttons if no session ID
        if(signButton) signButton.disabled = true;
        if(authenticateButton) authenticateButton.disabled = true;
    }
    
    // Function to show status message
    function showStatus(message, type = 'info') {
        if (statusMessage) {
            statusMessage.textContent = message;
            statusMessage.className = `status ${type}`;
            statusMessage.style.display = 'block';
        }
    }
    
    // Function to update user info display by fetching from server
    async function fetchAndDisplayUserInfo(did) {
        if (!did) {
            userInfoSection.style.display = 'none';
            if(signButton) signButton.disabled = true;
            return null;
        }
        try {
            const response = await fetch(`/api/get-user-info?did=${did}`);
            const data = await response.json();
            
            if (data.success && data.user) {
                if(userNameEl) userNameEl.textContent = data.user.name || '-';
                if(userEmailEl) userEmailEl.textContent = data.user.email || '-';
                if(userPhoneEl) userPhoneEl.textContent = data.user.phone || '-';
                if(userAddressEl) userAddressEl.textContent = data.user.address || '-';
                if(userDobEl) userDobEl.textContent = data.user.dateOfBirth || '-';
                if(userGenderEl) userGenderEl.textContent = data.user.gender || '-';
                
                userInfoSection.style.display = 'block';
                if(signButton) signButton.disabled = false;
                return data.user; // Return the fetched user data
            } else {
                showStatus(data.message || 'Failed to load user information', 'error');
                userInfoSection.style.display = 'none';
                if(signButton) signButton.disabled = true;
                return null;
            }
        } catch (error) {
            showStatus('Error loading user data: ' + error.message, 'error');
            userInfoSection.style.display = 'none';
            if(signButton) signButton.disabled = true;
            return null;
        }
    }
    
    // Function to confirm authentication and update Firestore
    async function confirmAuthenticationWithFirestore(did) {
        if (!sessionId) {
            showStatus('No session ID provided. Cannot authenticate.', 'error');
            return;
        }
        if (!did) {
            showStatus('No digital identity selected. Cannot authenticate.', 'error');
            return;
        }

        showStatus('Fetching user details...', 'info');
        const userDetails = await fetchAndDisplayUserInfo(did); // Also re-displays it

        if (!userDetails) {
            showStatus('Could not fetch user details for authentication.', 'error');
            return;
        }

        showStatus('Authenticating with OneID service (simulated)... Please wait.', 'info');
        if (authenticateButton) authenticateButton.disabled = true; // Disable button during process

        try {
            // Call the imported function from firebase-config.js
            await updateSessionOnScan(sessionId, did, userDetails);
            showStatus('Authentication successful! The session has been updated. You can now close this window.', 'success');
            if(signButton) signButton.disabled = true;
            // Consider adding analytics event here if analytics is set up

            setTimeout(() => {
                // Try to close the window, may not work in all browsers due to security
                window.close(); 
                // Fallback or alternative: show a message to manually close or redirect
                if (!window.closed) {
                    showStatus('Authentication complete. Please close this window or tab.', 'success');
                }
            }, 3000);

        } catch (error) {
            console.error("Error in confirmAuthenticationWithFirestore:", error);
            showStatus(`Authentication failed: ${error.message}`, 'error');
            if (authenticateButton) authenticateButton.disabled = false; // Re-enable button on error
        }
    }
    
    // Handle DID selection
    if (didSelector) {
        didSelector.addEventListener('change', function() {
            const selectedDid = didSelector.value;
            if (selectedDid) {
                fetchAndDisplayUserInfo(selectedDid);
                 if(authenticateButton) authenticateButton.disabled = true; // Require "Sign" first
                 if(signButton) signButton.disabled = false;
            } else {
                userInfoSection.style.display = 'none';
                if(signButton) signButton.disabled = true;
                if(authenticateButton) authenticateButton.disabled = true;
            }
        });
    }
    
    // Handle "Sign with OneID" button click (acts as a consent/pre-step)
    if (signButton) {
        signButton.addEventListener('click', function() {
            const selectedDid = didSelector.value;
            if (selectedDid) {
                // This button now just enables the next step
                showStatus('Identity selected and ready for authentication. Click \"Confirm Authentication\".', 'info');
                if(authenticateButton) authenticateButton.disabled = false;
                if(signButton) signButton.disabled = true; // Disable itself after click
            } else {
                showStatus('Please select a Digital ID first.', 'warning');
            }
        });
    }
    
    // Handle "Confirm Authentication" button click
    if (authenticateButton) {
        authenticateButton.addEventListener('click', function() {
            const selectedDid = didSelector.value;
            if (selectedDid && sessionId) {
                confirmAuthenticationWithFirestore(selectedDid);
            } else if (!selectedDid){
                showStatus('Please select your Digital ID first.', 'warning');
            } else {
                 showStatus('Session ID missing. Please re-scan QR.', 'error');
            }
        });
    }
    
    // Handle back button click
    if (backButton) {
        backButton.addEventListener('click', function() {
            // Optionally, update Firestore session to 'cancelled'
            // if (sessionId && typeof updateSessionAsCancelled === 'function') { 
            //    updateSessionAsCancelled(sessionId).catch(err => console.error("Error cancelling session:", err));
            // }
            showStatus('Authentication cancelled by user.', 'warning');
            setTimeout(() => window.close(), 1500);
        });
    }
    
    // Auto-authentication for demo if specified
    if (automatic && sessionId) {
        if (didSelector) didSelector.value = defaultIdentity;
        showStatus('Automatic demo: Authenticating with default identity...', 'info');
        // Directly call confirm, which includes fetching user info
        confirmAuthenticationWithFirestore(defaultIdentity);
    } else {
        // Initialize button states for manual flow
        if(signButton) signButton.disabled = true;
        if(authenticateButton) authenticateButton.disabled = true;
        if (didSelector && didSelector.value) { // If a DID is already selected (e.g. browser remembers)
             fetchAndDisplayUserInfo(didSelector.value);
             // signButton will be enabled by fetchAndDisplayUserInfo if successful
        }
    }
    console.log("mobile-demo.js loaded and initialized as a module.");
}); 