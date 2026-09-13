# Thirty More Meters

A Flutter app with GPS location tracking, achievements system, and Google Sign-In authentication built with Firebase.

## Features
- 🔐 Google Sign-In authentication
- 📍 GPS location tracking with real-time updates
- 🗺️ Interactive map with route tracking
- � Raw GPS points adjusted around mapped buildings
- �🏆 Achievement system with multiple badges
- 🎯 Custom map markers with user labels
- 💾 Save and view completed journeys
- ⏱️ Time tracking for journeys
- 📱 Cross-platform (Web, iOS, Android)
- 🎨 Modern Material Design UI
- 🔥 Firebase backend integration

## Setup Instructions

### Prerequisites
- Flutter SDK (latest stable version)
- Firebase project with Google Sign-In enabled
- Google OAuth Client ID configured
- Internet access for OpenStreetMap / Overpass building data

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
│   ├── journey_tracking_page.dart # Map and tracking functionality
│   ├── journeys_list_page.dart    # Saved journey history
│   └── journey_detail_page.dart   # Journey detail map and stats
├── services/
│   ├── auth_service.dart         # Authentication logic and Firebase integration
│   ├── achievement_service.dart  # Achievement system logic (async checks via compute)
│   ├── building_service.dart     # Overpass building data and point adjustment
│   ├── location_service.dart     # GPS location tracking
│   ├── routing_service.dart      # Route point passthrough (raw GPS)
│   └── save_service.dart         # Journey persistence (SQLite / SharedPreferences)
└── widgets/
    ├── bottom_panel_widget.dart  # Control panel with achievements and Save/Reset
    ├── center_location_button.dart # Center-on-current-location button
    ├── journeys_link.dart         # Link to saved journeys list
    ├── map_widget.dart           # Map display with markers and routes
    ├── marker_name_dialog.dart    # Marker label dialog
    └── permission_plate.dart      # Location permission prompt
```

## Authentication Flow
1. App launches → Shows AuthPage if user not authenticated
2. User clicks "Sign in with Google" → Triggers Google OAuth flow
3. Successful authentication → Redirects to HomePage
4. User can select map tracking → Opens JourneyTrackingPage
5. User can sign out → Returns to AuthPage

## Main Features

### Location Tracking
- Real-time GPS location updates
- Background location support
- Raw GPS points adjusted outside mapped buildings (Overpass)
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
- Raw GPS points used instead of road routing; `RoutingService` is a passthrough
- Building polygons are fetched from OpenStreetMap via Overpass API
- Modular architecture with separated services and widgets
- Data-driven achievement system with reusable UI components
- Heavy achievement calculations offloaded to a separate isolate via `compute`

## Technologies Used
- **Flutter** - UI framework
- **Firebase Authentication** - User authentication
- **Google Sign-In** - OAuth provider
- **flutter_map** - Map display
- **latlong2** - Coordinate math and distance
- **location** - GPS location tracking
- **OpenStreetMap / Overpass API** - Building polygons
- **sqflite** - Mobile local persistence
- **SharedPreferences** - Web local persistence
- **Material Design** - UI components
- **Firebase Core** - Firebase SDK integration
