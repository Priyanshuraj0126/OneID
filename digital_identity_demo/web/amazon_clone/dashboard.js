import { auth, signOut } from './firebase-config.js';
import { onAuthStateChanged } from "https://www.gstatic.com/firebasejs/10.1.0/firebase-auth.js";

document.addEventListener('DOMContentLoaded', function() {
    // DOM Elements for Dashboard View
    const loginSection = document.getElementById('login-section'); 
    const welcomeSection = document.getElementById('welcome-section');
    const profileCardSection = document.getElementById('profile-card-section');
    const recommendationsSection = document.getElementById('recommendations-section');
    const oneidBenefitsSection = document.getElementById('oneid-benefits-section');
    
    const userGreeting = document.getElementById('user-greeting');
    const userNameSpan = document.getElementById('user-name');
    const userEmailSpan = document.getElementById('user-email');
    const userPhoneSpan = document.getElementById('user-phone');
    const userAddressSpan = document.getElementById('user-address');
    const userDobSpan = document.getElementById('user-dob');
    const userGenderSpan = document.getElementById('user-gender');
    const logoutButton = document.getElementById('logout-button');

    function updateDashboardUI(userDetails) {
        if (!userDetails) {
            if(userGreeting) userGreeting.textContent = 'Hello, Guest';
            if(userNameSpan) userNameSpan.textContent = 'N/A';
            if(userEmailSpan) userEmailSpan.textContent = 'N/A';
            // ... (set other fields to N/A or default) ...
            return;
        }
        if(userGreeting) userGreeting.textContent = `Hello, ${userDetails.name ? userDetails.name.split(' ')[0] : 'User'}`;
        if(userNameSpan) userNameSpan.textContent = userDetails.name || 'N/A';
        if(userEmailSpan) userEmailSpan.textContent = userDetails.email || 'N/A';
        if(userPhoneSpan) userPhoneSpan.textContent = userDetails.phone || 'N/A';
        if(userAddressSpan) userAddressSpan.textContent = userDetails.address || 'N/A';
        if(userDobSpan) userDobSpan.textContent = userDetails.dateOfBirth || 'N/A';
        if(userGenderSpan) userGenderSpan.textContent = userDetails.gender || 'N/A';
    }

    function showAuthenticatedView() {
        if(loginSection) loginSection.style.display = 'none';
        if(welcomeSection) welcomeSection.style.display = 'block';
        if(profileCardSection) profileCardSection.style.display = 'block';
        if(recommendationsSection) recommendationsSection.style.display = 'block';
        if(oneidBenefitsSection) oneidBenefitsSection.style.display = 'block';
        if(logoutButton) logoutButton.style.display = 'inline-block';
    }

    function redirectToLogin() {
        window.location.href = '/'; 
    }

    if (logoutButton) {
        logoutButton.addEventListener('click', () => {
            localStorage.removeItem('oneIdUserDetails');
            localStorage.removeItem('oneIdDid');
            // Use imported signOut function with auth
            if (auth) {
                signOut(auth).then(() => {
                    redirectToLogin();
                }).catch((error) => {
                    console.error('Firebase sign out error:', error);
                    redirectToLogin(); 
                });
            } else {
                redirectToLogin();
            }
        });
    }

    // Main logic: Check auth status
    const storedUserDetailsString = localStorage.getItem('oneIdUserDetails');
    if (storedUserDetailsString) {
        try {
            const user = JSON.parse(storedUserDetailsString);
            updateDashboardUI(user);
            showAuthenticatedView();
        } catch (e) {
            console.error('Error parsing stored user details:', e);
            localStorage.removeItem('oneIdUserDetails');
            redirectToLogin();
        }
    } else {
        // If no OneID details, check Firebase auth state (for email/password users)
        if (auth) {
            onAuthStateChanged(auth, function(firebaseUser) {
                if (firebaseUser) {
                    // User is signed in with Firebase (e.g., email/password)
                    console.log('Firebase user signed in:', firebaseUser);
                    const profileData = {
                        name: firebaseUser.displayName || (firebaseUser.email ? firebaseUser.email.split('@')[0] : 'User'),
                        email: firebaseUser.email,
                        // Other fields would need to be fetched or stored during registration/login
                    };
                    updateDashboardUI(profileData);
                    showAuthenticatedView();
                } else {
                    // No Firebase user and no OneID user from localStorage
                    redirectToLogin();
                }
            });
        } else {
            // Firebase auth not available, and no OneID user from localStorage
            redirectToLogin();
        }
    }
    console.log('dashboard.js initialized as a module.');
}); 