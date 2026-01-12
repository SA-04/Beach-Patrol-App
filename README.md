# Beach Patrol Mobile App

A mobile application for Birds New Zealand volunteers to monitor seabird mortality along New Zealand coastlines.

![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20Android-blue)
![Flutter](https://img.shields.io/badge/Flutter-3.38.5-02569B?logo=flutter)
![Python](https://img.shields.io/badge/Python-3.13-3776AB?logo=python)

## Overview

Beach Patrol is an offline-first mobile application that enables citizen scientists to conduct professional seabird mortality surveys. The app provides GPS route tracking, photo documentation, species identification, and seamless data synchronization with a central server.

### Key Features

- **📍 GPS Route Tracking** - Automatically tracks your entire patrol route with continuous location recording
- **📸 Photo Documentation** - Capture and geo-tag bird observations with your device camera
- **💾 Offline First** - Works completely without internet; sync when connectivity is available
- **🐧 Species Database** - Comprehensive NZ seabird species list with searchable interface
- **📊 Patrol Summaries** - Professional reports showing distance, observations, and route data
- **☁️ Cloud Sync** - Upload complete patrol data (route + observations + photos) to server
- **🗑️ Full CRUD** - Create, view, and delete patrols with bidirectional server sync

## Tech Stack

### Frontend (Mobile App)
- **Framework**: Flutter 3.38.5 / Dart 3.10.4
- **Database**: SQLite (offline storage)
- **GPS**: Geolocator package
- **Camera**: Image Picker & Camera packages
- **State Management**: Provider pattern

### Backend (API Server)
- **Framework**: FastAPI (Python)
- **Database**: SQLAlchemy + SQLite
- **API**: RESTful endpoints
- **Storage**: Local filesystem for photos

## Project Structure

```
beach_patrol_app/
├── lib/
│   ├── main.dart                    # App entry point
│   ├── models/                      # Data models
│   │   ├── patrol.dart
│   │   ├── observation.dart
│   │   ├── gps_point.dart
│   │   └── species.dart
│   ├── services/                    # Business logic
│   │   ├── database_helper.dart     # SQLite operations
│   │   ├── gps_service.dart         # GPS tracking
│   │   ├── species_service.dart     # Species data loading
│   │   ├── api_service.dart         # HTTP client
│   │   └── sync_service.dart        # Data synchronization
│   └── screens/                     # UI screens
│       ├── dashboard_screen.dart    # Patrol list
│       ├── active_patrol_screen.dart
│       ├── add_observation_screen.dart
│       └── patrol_detail_screen.dart
├── backend/
│   └── app/
│       ├── main.py                  # FastAPI app
│       ├── database.py              # Database config
│       ├── models.py                # SQLAlchemy models
│       └── api/                     # API endpoints
│           ├── patrols.py
│           ├── observations.py
│           └── photos.py
├── API_DOCUMENTATION.md             # Complete API reference
├── BRANDING_GUIDE.md                # App branding & design guidelines
├── DEMO_WALKTHROUGH.md              # Step-by-step demo guide
└── README.md                        # This file
```

## Quick Start

### Prerequisites

- **Flutter SDK**: 3.38.5 or higher
- **Xcode**: 16.2+ (for iOS development)
- **Python**: 3.10+ (for backend)
- **iOS Simulator** or physical iOS device

### 1. Clone Repository

```bash
cd /path/to/your/projects
# If this is an existing project, navigate to the beach_patrol_app directory
cd beach_patrol_app
```

### 2. Setup Backend

```bash
# Navigate to backend directory
cd backend

# Create virtual environment
python3 -m venv venv
source venv/bin/activate  # On macOS/Linux

# Install dependencies
pip install -r requirements.txt

# Start server
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

**Verify backend is running:**
- Open: http://localhost:8000/health
- Should return: `{"status":"healthy"}`
- API docs: http://localhost:8000/docs

### 3. Setup Flutter App

```bash
# Open new terminal window
cd beach_patrol_app  # or navigate back to project root

# Get dependencies
flutter pub get

# Run on iOS Simulator
flutter run
```

### 4. Configure GPS Simulation (iOS Simulator Only)

For testing GPS tracking in the simulator:

1. In iOS Simulator, go to: **Features → Location**
2. Select: **City Bicycle Ride** (simulates realistic movement)

### 5. Complete Your First Patrol

See **[DEMO_WALKTHROUGH.md](DEMO_WALKTHROUGH.md)** for a complete step-by-step guide to using the app.

**Quick Test:**
1. Tap **"Start New Patrol"**
2. Tap **"Add Bird Observation"**
3. Select a species, take/choose a photo, add notes
4. Tap **"End Patrol"**
5. Tap **Sync button** (cloud icon)
6. View your patrol details

## Documentation

- **[API_DOCUMENTATION.md](backend/API_DOCUMENTATION.md)** - Complete API endpoint reference with examples
- **[BRANDING_GUIDE.md](BRANDING_GUIDE.md)** - App design, colors, icons, and branding guidelines
- **[DEMO_WALKTHROUGH.md](DEMO_WALKTHROUGH.md)** - Step-by-step demo script and usage guide
- **[5-day-development-plan.md](../5-day-development-plan.md)** - Original project development plan

## Database Schema

### Mobile App (SQLite)

**Patrols Table**
- `id` (INTEGER PRIMARY KEY)
- `start_time` (TEXT) - ISO 8601 datetime
- `end_time` (TEXT) - ISO 8601 datetime
- `total_distance` (REAL) - Distance in kilometers
- `sync_status` (TEXT) - 'pending' or 'synced'
- `weather` (TEXT)
- `beach_conditions` (TEXT)
- `notes` (TEXT)
- `server_id` (INTEGER) - Server patrol ID after sync

**GPS Points Table**
- `id`, `patrol_id`, `latitude`, `longitude`, `timestamp`, `accuracy`

**Observations Table**
- `id`, `patrol_id`, `species`, `count`, `condition`, `notes`, `latitude`, `longitude`, `timestamp`, `photo_path`

**Species Table**
- `id`, `common_name`, `scientific_name`, `category`

### Backend (SQLite)

Similar schema optimized for server-side storage. See [API_DOCUMENTATION.md](backend/API_DOCUMENTATION.md) for details.

## API Endpoints

### Base URL
```
http://localhost:8000
```

### Core Endpoints
- `GET /health` - Health check
- `POST /api/v1/patrols/` - Create patrol
- `GET /api/v1/patrols/{id}` - Get patrol details
- `DELETE /api/v1/patrols/{id}` - Delete patrol (cascades to GPS/observations/photos)
- `POST /api/v1/patrols/{id}/gps` - Upload GPS points
- `POST /api/v1/observations/bulk` - Upload observations
- `POST /api/v1/photos/upload` - Upload photo

See **[API_DOCUMENTATION.md](backend/API_DOCUMENTATION.md)** for complete reference.

## Features Checklist

### Core Features (Completed ✅)
- ✅ GPS route tracking throughout patrol
- ✅ Bird observation entry with photos
- ✅ Offline SQLite storage
- ✅ Photo capture with location tagging
- ✅ Species searchable database (NZ seabirds)
- ✅ Manual sync to server
- ✅ Professional UI with Material Design 3
- ✅ Patrol detail summaries
- ✅ Delete patrols (device + server)
- ✅ Complete CRUD operations
- ✅ Backend API with FastAPI
- ✅ Photo uploads with MIME type detection

### Documentation (Completed ✅)
- ✅ API documentation
- ✅ Branding guide
- ✅ Demo walkthrough
- ✅ README

### Pending Enhancements
- ⏳ Custom app icon
- ⏳ Custom splash screen
- ⏳ Automatic background sync
- ⏳ Weather auto-detection via API
- ⏳ GPS route visualization on map
- ⏳ Data export (CSV/Excel)
- ⏳ User authentication
- ⏳ Cloud deployment
- ⏳ Android testing

## Development Timeline

This app was built following a 5-day development plan:

- **Day 1**: Setup + GPS Tracking Foundation
- **Day 2**: Patrol Workflow + Database
- **Day 3**: Bird Observation Form + Camera
- **Day 4**: Mock Server Integration
- **Day 5**: Polish + Testing + Species Data + Documentation

See [5-day-development-plan.md](../5-day-development-plan.md) for detailed breakdown.

## Testing

### Manual Testing Checklist

#### GPS Tracking
- [ ] Start patrol begins GPS tracking
- [ ] Distance updates as you move (use simulator location simulation)
- [ ] GPS points saved to database
- [ ] End patrol stops tracking

#### Observations
- [ ] Add observation form validation works
- [ ] Species search/filter works
- [ ] Photo capture/selection works
- [ ] GPS coordinates auto-captured
- [ ] Observation saves to database

#### Sync
- [ ] Sync uploads patrol data to server
- [ ] GPS points received by server
- [ ] Photos uploaded successfully
- [ ] Observations linked correctly
- [ ] Sync status updates to 'synced'

#### Delete
- [ ] Delete prompt appears
- [ ] Local deletion works
- [ ] Server deletion works for synced patrols
- [ ] Photos deleted from server filesystem

### Running Tests

```bash
# Flutter widget tests (if implemented)
flutter test

# Backend tests (if implemented)
cd backend
pytest
```

## Troubleshooting

### "GPS distance always 0"
- **Issue**: iOS Simulator uses fixed location by default
- **Fix**: Features → Location → City Bicycle Ride

### "Camera not available"
- **Issue**: iOS Simulator doesn't have camera hardware
- **Fix**: Use "From Gallery" option or test on real device

### "Sync failed"
- **Issue**: Backend server not running
- **Fix**: Start backend: `uvicorn app.main:app --reload`

### "Photo upload fails"
- **Issue**: MIME type detection or server not configured
- **Fix**: Ensure `mime` package installed and backend running

### "Database version mismatch"
- **Issue**: Database schema updated
- **Fix**: Uninstall and reinstall app (resets database)

## Contributing

This is a prototype/research project for Birds New Zealand. For production deployment:

1. Add user authentication (JWT tokens)
2. Implement proper error handling and logging
3. Add comprehensive testing (unit, integration, E2E)
4. Set up CI/CD pipeline
5. Deploy backend to cloud (AWS, GCP, Render)
6. Submit iOS app to App Store
7. Test and optimize for Android

## Security Considerations

### Current State (Development)
- ⚠️ No authentication
- ⚠️ HTTP only (no HTTPS)
- ⚠️ No rate limiting
- ⚠️ No input sanitization
- ⚠️ SQLite for both mobile and server

### Production Requirements
- ✅ Add JWT authentication
- ✅ Implement HTTPS/TLS
- ✅ Add rate limiting
- ✅ Input validation and sanitization
- ✅ Migrate to PostgreSQL for server
- ✅ Implement proper error handling
- ✅ Add logging and monitoring
- ✅ Secure photo storage (S3/GCS)

## License

[Add appropriate license]

## Acknowledgments

- **Birds New Zealand** - Project sponsor and domain expertise
- **Flutter Team** - Cross-platform framework
- **FastAPI** - Modern Python web framework

## Contact

For questions, issues, or contributions:
- **Email**: [your-email]
- **GitHub**: [repository-url]
- **Organization**: Birds New Zealand

---

## Screenshots

### Dashboard
List of all patrols with sync status indicators

### Active Patrol
Real-time GPS tracking with observation count

### Add Observation
Species selection, photo capture, and notes

### Patrol Details
Comprehensive summary with stats, observations, and route data

---

**Built with ❤️ for seabird conservation in Aotearoa New Zealand**
