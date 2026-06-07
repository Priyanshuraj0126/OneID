// Get Firebase modules from window.firebaseModules (loaded in HTML)
const { initializeApp, getAnalytics, getFirestore, getAuth } = window.firebaseModules;

// Import Firestore functions from CDN
import { 
  serverTimestamp, 
  collection, 
  doc, 
  setDoc, 
  onSnapshot, 
  updateDoc 
} from "https://www.gstatic.com/firebasejs/10.1.0/firebase-firestore.js";

// Import Auth functions from CDN
import {
  signInWithEmailAndPassword,
  signOut,
  onAuthStateChanged
} from "https://www.gstatic.com/firebasejs/10.1.0/firebase-auth.js";

// TODO: Add SDKs for Firebase products that you want to use
// https://firebase.google.com/docs/web/setup#available-libraries

// Your web app's Firebase configuration
// For Firebase JS SDK v7.20.0 and later, measurementId is optional
const firebaseConfig = {
  apiKey: "AIzaSyBHNAmrup9oL31bOdceQPFibuoBdHFJsgs",
  authDomain: "oneid-a3f52.firebaseapp.com",
  projectId: "oneid-a3f52",
  storageBucket: "oneid-a3f52.firebasestorage.app",
  messagingSenderId: "996862507558",
  appId: "1:996862507558:web:e3e7926d1b68620963c4e7",
  measurementId: "G-93B7Z49BLH"
};

// Initialize Firebase
const app = initializeApp(firebaseConfig);
const analytics = getAnalytics(app);
const db = getFirestore(app); // Initialized Firestore
const auth = getAuth(app); // Initialize Firebase Auth

// OneID specific configuration
const oneIdConfig = {
  apiEndpoint: "https://api.oneid.example.com",
  clientId: "your-oneid-client-id",
  redirectUri: window.location.origin + "/auth-callback.html"
};

// Function to handle OneID authentication (legacy, for reference or other flows)
function authenticateWithOneId() {
  // Show an alert to indicate the process has started
  alert("Connecting to OneID... This is a simulation in the demo version.");
  
  console.log("Authenticating with OneID");
  return new Promise((resolve, reject) => {
    // Simulate loading with a short delay
    setTimeout(() => {
      // In a demo, automatically resolve with mock data
      resolve({
        userId: "oneid-user-123",
        token: "sample-auth-token",
        profile: {
          name: "Demo User",
          email: "demo.user@example.com"
        }
      });
    }, 1500);
  });
}

// Function to create QR session in Firestore
async function createQrSession(sessionId) { // sessionId is provided by generateSessionId
  try {
    // MOCK IMPLEMENTATION - No Firestore access needed
    console.log("Creating mock QR session with ID:", sessionId);
    
    // Store the session data in localStorage to simulate Firestore
    const sessionData = {
      created: new Date().toISOString(),
      status: 'pending',
      userId: null,
      userDetails: null,
      did: null
    };
    
    // Store in localStorage
    localStorage.setItem(`qr_session_${sessionId}`, JSON.stringify(sessionData));
    
    console.log("Mock QR Session created with ID:", sessionId);
    return sessionId;
  } catch (error) {
    console.error("Error creating QR session:", error);
    throw error; // Re-throw to be handled by caller
  }
}

// Function to listen for QR session status changes
function listenToQrSession(sessionId, callbacks) {
  console.log("Setting up mock listener for session:", sessionId);
  
  // Initialize mock polling interval
  const pollInterval = 2000; // 2 seconds
  
  // Store the intervalId so we can clear it later
  const intervalId = setInterval(() => {
    try {
      // Get the session data from localStorage
      const sessionDataStr = localStorage.getItem(`qr_session_${sessionId}`);
      
      if (!sessionDataStr) {
        console.log(`Session ${sessionId} not found in localStorage`);
        if (callbacks.onError) {
          callbacks.onError(new Error("Session not found"));
        }
        return;
      }
      
      const sessionData = JSON.parse(sessionDataStr);
      console.log(`Polling session ${sessionId} data:`, sessionData);
      
      // Call the appropriate callback based on status
      if (sessionData.status === 'authenticated' && callbacks.onAuthenticated) {
        clearInterval(intervalId); // Stop polling
        callbacks.onAuthenticated(sessionData);
      } else if (sessionData.status === 'cancelled' && callbacks.onCancelled) {
        clearInterval(intervalId); // Stop polling
        callbacks.onCancelled();
      } else if (sessionData.status === 'expired' && callbacks.onExpired) {
        clearInterval(intervalId); // Stop polling
        callbacks.onExpired();
      } else if (sessionData.status === 'pending' && callbacks.onPending) {
        callbacks.onPending();
        
        // FOR DEMO: Simulate authentication after 10 seconds
        if (!window.authSimulated) {
          window.authSimulated = true;
          console.log("Will simulate authentication after 10 seconds");
          
          setTimeout(() => {
            // Update the session to authenticated
            const mockUserData = {
              name: "Demo User",
              email: "demo.user@example.com",
              phone: "+91 9876543210",
              address: "123 Main St, Mumbai, India",
              dateOfBirth: "01/01/1990",
              gender: "Prefer not to say"
            };
            
            const updatedSession = {
              ...sessionData,
              status: 'authenticated',
              userDetails: mockUserData,
              did: "did:oneid:sample123456789",
              authenticatedAt: new Date().toISOString()
            };
            
            localStorage.setItem(`qr_session_${sessionId}`, JSON.stringify(updatedSession));
            console.log("Simulated authentication completed for session:", sessionId);
            
            // Store user details in localStorage for dashboard
            localStorage.setItem('oneIdUserDetails', JSON.stringify(mockUserData));
            localStorage.setItem('oneIdDid', "did:oneid:sample123456789");
          }, 10000);
        }
      }
    } catch (error) {
      console.error("Error in mock session listener:", error);
      if (callbacks.onError) {
        callbacks.onError(error);
      }
    }
  }, pollInterval);
  
  // Return a function to unsubscribe
  return () => {
    clearInterval(intervalId);
    console.log(`Stopped listening to session ${sessionId}`);
  };
}

// Function to update session in Firestore after QR scan
async function updateSessionOnScan(sessionId, did, userDetails) {
  try {
    // Get the current session data
    const sessionDataStr = localStorage.getItem(`qr_session_${sessionId}`);
    
    if (!sessionDataStr) {
      throw new Error(`Session ${sessionId} not found`);
    }
    
    const sessionData = JSON.parse(sessionDataStr);
    
    // Update the session data
    const updatedSession = {
      ...sessionData,
      status: 'authenticated',
      did: did,
      userDetails: userDetails,
      authenticatedAt: new Date().toISOString()
    };
    
    // Store the updated session
    localStorage.setItem(`qr_session_${sessionId}`, JSON.stringify(updatedSession));
    
    console.log(`Mock session ${sessionId} updated to authenticated`);
  } catch (error) {
    console.error(`Error updating mock session ${sessionId}:`, error);
    throw error;
  }
}

// Helper function to generate a random session ID (can be used by dashboard)
function generateSessionId(length = 20) {
  const characters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  let result = '';
  for (let i = 0; i < length; i++) {
    result += characters.charAt(Math.floor(Math.random() * characters.length));
  }
  return result;
}

// Export functions that need to be used externally
// Note: In a browser environment with <script> tags, functions are typically global
// or attached to a global object. For ES6 modules, you'd use export.
// For now, these will be available globally as firebase-config.js is loaded. 

// Export Firebase SDK functions and instances, and custom utilities
export {
    // Firebase App Initialization
    app,
    analytics,
    db,
    auth,
    firebaseConfig, // if needed directly by other modules, though unlikely
    
    // Auth functions
    signInWithEmailAndPassword,
    signOut,
    onAuthStateChanged,
    
    // Firestore functions (re-exporting for convenience)
    serverTimestamp,
    collection,
    doc,
    setDoc,
    onSnapshot,
    updateDoc,

    // OneID specific config and functions
    oneIdConfig,
    authenticateWithOneId, // If this mock is still used/needed elsewhere
    createQrSession,
    listenToQrSession,
    updateSessionOnScan,
    generateSessionId
}; 