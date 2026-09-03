# Thirty More Meters

A Flutter app with GPS location tracking, achievements system, and Google Sign-In authentication built with Firebase.

## Features
- 🔐 Google Sign-In authentication
- 📍 GPS location tracking with real-time updates
- 🗺️ Interactive map with route tracking
- 🏆 Achievement system with multiple badges
- 🎯 Custom map markers with user labels
- ⏱️ Time tracking for journeys
- 📱 Cross-platform (Web, iOS, Android)
- 🎨 Modern Material Design UI
- 🔥 Firebase backend integration

## Setup Instructions

### Prerequisites
- Flutter SDK (latest stable version)
- Firebase project with Google Sign-In enabled
- Google OAuth Client ID configured
- OSRM routing server for pedestrian routes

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

3. **Location Permissions**:
   - Android: Permissions already configured in `AndroidManifest.xml`
   - iOS: Permissions already configured in `Info.plist`

4. **Environment Variables**:
   - Firebase configuration is located in `lib/main.dart` for web
   - For mobile, Firebase uses `google-services.json` (Android) and `GoogleService-Info.plist` (iOS)

## Project Structure
```
lib/
├── main.dart                      # App entry point with Firebase initialization
├── models/
│   └── achievement_model.dart     # Achievement data model
├── pages/
│   ├── auth_page.dart             # Authentication UI
│   ├── home_page.dart            # Post-authentication home screen
│   └── map_page.dart             # Map and tracking functionality
├── services/
│   ├── auth_service.dart         # Authentication logic and Firebase integration
│   ├── location_service.dart     # GPS location tracking
│   ├── routing_service.dart      # OSRM routing for pedestrian paths
│   └── achievement_service.dart  # Achievement system logic
└── widgets/
    ├── bottom_panel_widget.dart  # Control panel with achievements
    └── map_widget.dart           # Map display with markers and routes
```

## Authentication Flow
1. App launches → Shows AuthPage if user not authenticated
2. User clicks "Sign in with Google" → Triggers Google OAuth flow
3. Successful authentication → Redirects to HomePage
4. User can select map tracking → Opens MapPage
5. User can sign out → Returns to AuthPage

## Main Features

### Location Tracking
- Real-time GPS location updates
- Background location support
- Pedestrian route calculation using OSRM
- Path visualization on map
- Custom marker placement

### Achievement System
- **First Steps**: Awarded when starting tracking
- **Loop Master**: Awarded when path crosses itself
- **Patient Walker**: Awarded when stationary for 30+ seconds
- **Journey End**: Awarded when stopping tracking
- Achievement display in horizontal carousel

### Time Tracking
- Real-time duration display during tracking
- Last session duration after stopping
- MM:SS or HH:MM:SS format

### Custom Markers
- Automatic marker prompt when stationary >30 seconds
- User-defined marker labels
- Tap markers to view labels
- Persistent marker display on map

## Development Notes
- Uses singleton pattern for AuthService to prevent multiple Google Sign-In instances
- Firebase initialized differently for web vs mobile platforms
- StreamBuilder handles authentication state changes reactively
- Error handling for both Firebase and Google Sign-In exceptions
- Location tracking with lifecycle safety checks to prevent setState errors
- Modular architecture with separated services and widgets
- Data-driven achievement system with reusable UI components

## Technologies Used
- **Flutter** - UI framework
- **Firebase Authentication** - User authentication
- **Google Sign-In** - OAuth provider
- **flutter_map** - Map display
- **location** - GPS location tracking
- **OSRM** - Pedestrian routing API
- **Material Design** - UI components
- **Firebase Core** - Firebase SDK integration
