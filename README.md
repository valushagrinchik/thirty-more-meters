# Thirty More Meters

A Flutter app with Google Sign-In authentication built with Firebase.

## Features
- 🔐 Google Sign-In authentication
- 📱 Cross-platform (Web, iOS, Android)
- 🎨 Modern Material Design UI
- 🔥 Firebase backend integration

## Setup Instructions

### Prerequisites
- Flutter SDK (latest stable version)
- Firebase project with Google Sign-In enabled
- Google OAuth Client ID configured

### Installation
```bash
# Clone the repository
git clone <repository-url>

# Install dependencies
cd thirty_more_meters
flutter pub get

# Run the app
flutter run -d chrome          # For web development
flutter run                 # For mobile development
```

### Configuration
1. **Firebase Setup**:
   - Create Firebase project at [Firebase Console](https://console.firebase.google.com/)
   - Enable Authentication → Google Sign-In
   - Add Web OAuth Client ID to `web/index.html`

2. **Google OAuth Setup**:
   - Go to [Google Cloud Console](https://console.cloud.google.com/)
   - Create OAuth 2.0 Client ID for Web application
   - Add authorized JavaScript origins for development/production

3. **Environment Variables**:
   - Firebase configuration is located in `lib/main.dart` for web
   - For mobile, Firebase uses `google-services.json` (Android) and `GoogleService-Info.plist` (iOS)

## Project Structure
```
lib/
├── main.dart              # App entry point with Firebase initialization
├── pages/
│   ├── auth_page.dart     # Authentication UI
│   └── home_page.dart    # Post-authentication home screen
└── services/
    └── auth_service.dart   # Authentication logic and Firebase integration
```

## Authentication Flow
1. App launches → Shows AuthPage if user not authenticated
2. User clicks "Sign in with Google" → Triggers Google OAuth flow
3. Successful authentication → Redirects to HomePage
4. User can sign out → Returns to AuthPage

## Development Notes
- Uses singleton pattern for AuthService to prevent multiple Google Sign-In instances
- Firebase initialized differently for web vs mobile platforms
- StreamBuilder handles authentication state changes reactively
- Error handling for both Firebase and Google Sign-In exceptions

## Technologies Used
- **Flutter** - UI framework
- **Firebase Authentication** - User authentication
- **Google Sign-In** - OAuth provider
- **Material Design** - UI components
- **Firebase Core** - Firebase SDK integration
