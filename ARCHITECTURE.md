# Beach Patrol App - Complete Architecture Documentation

## 1. High-Level Architecture Overview

The Beach Patrol app follows a **layered architecture** with **offline-first design**:

```
┌─────────────────────────────────────────────────────────────┐
│                     PRESENTATION LAYER                       │
│                    (UI/Screens/Widgets)                      │
│         Dashboard, Active Patrol, Patrol Detail             │
└─────────────────────────────────────────────────────────────┘
                            ↓↑
┌─────────────────────────────────────────────────────────────┐
│                   BUSINESS LOGIC LAYER                       │
│                  (Services/State Management)                 │
│      GPS, Species, Connectivity, Sync, API Services         │
└─────────────────────────────────────────────────────────────┘
                            ↓↑
┌─────────────────────────────────────────────────────────────┐
│                      DATA LAYER                              │
│              (Local DB, Models, Backend API)                 │
│         SQLite Database ←→ Backend Server (FastAPI)         │
└─────────────────────────────────────────────────────────────┘
```

## 2. Project Structure

```
beach_patrol_app/
│
├── lib/
│   ├── main.dart                    # App entry point
│   │
│   ├── models/                      # Data models (entities)
│   │   ├── patrol.dart              # Patrol entity
│   │   ├── observation.dart         # Bird observation entity
│   │   ├── gps_point.dart          # GPS coordinate entity
│   │   └── species.dart            # Bird species entity
│   │
│   ├── screens/                     # UI screens (presentation layer)
│   │   ├── dashboard_screen.dart   # Home screen with map
│   │   ├── active_patrol_screen.dart # Live patrol tracking
│   │   ├── patrol_detail_screen.dart # Past patrol details
│   │   └── add_observation_screen.dart # Add bird observation
│   │
│   └── services/                    # Business logic services
│       ├── database_helper.dart    # Local SQLite operations
│       ├── gps_service.dart        # GPS tracking logic
│       ├── api_service.dart        # Backend API communication
│       ├── sync_service.dart       # Sync local → server
│       ├── connectivity_service.dart # Network monitoring
│       └── species_service.dart    # Load bird species data
│
├── backend/                         # Python FastAPI server
│   ├── app/
│   │   ├── main.py                 # FastAPI app entry
│   │   ├── database.py             # SQLite connection
│   │   ├── models.py               # Database models (SQLAlchemy)
│   │   ├── schemas.py              # Pydantic validation schemas
│   │   └── routers/                # API endpoints
│   │       ├── patrols.py          # Patrol CRUD
│   │       ├── observations.py     # Observation CRUD
│   │       ├── gps.py              # GPS point storage
│   │       └── photos.py           # Photo upload
│   │
│   └── beach_patrol.db             # Server-side SQLite database
│
└── assets/
    └── data/
        └── bird-species-list.csv   # 188 NZ bird species
```

---

## 3. Architecture Layers (Top to Bottom)

### 🎨 LAYER 1: PRESENTATION LAYER (UI)
**Location:** `lib/screens/`

#### What It Does:
- Displays UI to the user
- Handles user interactions (button clicks, form input)
- Shows data from services
- NO business logic - just display and user input

#### Key Screens:

**1. DashboardScreen** (`dashboard_screen.dart`)
```
Purpose: Home screen - starting point of the app
Components:
  - Full-screen OpenStreetMap showing current location
  - "Start Patrol" button
  - "Previous Patrols" button (opens bottom sheet)
  - WiFi status indicator
  - Sync button

Data Flow:
  User clicks "Start Patrol"
    → Navigates to ActivePatrolScreen
  User clicks list icon
    → Shows previous patrols from DatabaseHelper
  User clicks sync button
    → Calls SyncService.syncAllPendingPatrols()
```

**2. ActivePatrolScreen** (`active_patrol_screen.dart`)
```
Purpose: Live patrol tracking with real-time GPS route
Components:
  - Full-screen map with real-time polyline
  - Timer showing elapsed time
  - GPS stats (distance, points recorded)
  - "Add Observation" button
  - "End Patrol" button
  - Observation markers on map

How It Works:
  1. Creates new Patrol in local DB
  2. Starts GpsService.startTracking()
  3. Every 10 seconds: updates map with new GPS points
  4. User adds observations → saves to local DB
  5. User ends patrol → saves endTime, calculates distance
  6. Navigates back to dashboard

State Management:
  - _currentPatrol: Patrol?
  - _isTracking: bool
  - _elapsedSeconds: int
  - _gpsPoints: List<GpsPoint>
  - _observations: List<Observation>
  - _currentLocation: LatLng?
```

**3. AddObservationScreen** (`add_observation_screen.dart`)
```
Purpose: Form to record a bird observation
Components:
  - Photo capture (camera or gallery)
  - Species dropdown (188 species)
  - Count input
  - Condition radio buttons
  - Notes text field
  - GPS coordinates (auto-filled)

Data Flow:
  1. User opens screen → loads species from SpeciesService
  2. User takes photo → saved temporarily as XFile
  3. User fills form → validates input
  4. User saves → creates Observation object
  5. Observation saved to local DB via DatabaseHelper
  6. Photo copied to app's permanent directory
  7. Returns to ActivePatrolScreen
```

**4. PatrolDetailScreen** (`patrol_detail_screen.dart`)
```
Purpose: View completed patrol details
Components:
  - Header with date, time, duration
  - Route map with polyline
  - Photo markers (tap to view observation)
  - Statistics card
  - List of observations
  - Notes section
  - Delete button

Data Flow:
  1. Loads patrol from DB (passed as parameter)
  2. Loads all observations for patrol
  3. Loads all GPS points for patrol
  4. Renders map with complete route
  5. User taps photo marker → shows observation dialog
  6. User deletes patrol → deletes from local DB + server
```

---

### 🧠 LAYER 2: BUSINESS LOGIC LAYER (Services)
**Location:** `lib/services/`

#### What It Does:
- Contains all business logic and rules
- Manages application state
- Coordinates between UI and data layers
- NO UI code - pure logic

#### Key Services:

**1. GpsService** (`gps_service.dart`)
```dart
Purpose: Handles all GPS tracking operations

Key Responsibilities:
  - Request location permissions
  - Start/stop GPS tracking
  - Record GPS points to database
  - Calculate distance traveled
  - Filter out inaccurate GPS readings (>30m accuracy)

Architecture Pattern: Singleton
  static final GpsService instance = GpsService._init();

Key Properties:
  - _currentPatrolId: int?              // Which patrol is being tracked
  - _positionStreamSubscription: StreamSubscription?  // GPS listener
  - _routePoints: List<GpsPoint>        // In-memory route cache
  - _totalDistance: double              // Accumulated distance in meters
  - _lastPosition: Position?            // For distance calculation

Key Methods:
  Future<bool> checkPermissions()
    → Checks if app has location permissions
    → Requests if not granted
    → Returns true if granted

  Future<Position?> getCurrentLocation()
    → Gets single GPS reading
    → Used for current location marker

  Future<void> startTracking(int patrolId)
    → Sets up GPS stream listener
    → Listens for position updates every 10 meters
    → Filters accuracy > 30m (ignores poor readings)
    → Saves each point to local DB
    → Calculates running distance

  Future<void> stopTracking()
    → Cancels GPS stream
    → Returns total distance
    → Clears tracking state

Data Flow:
  Active Patrol starts
    → startTracking(patrolId)
    → Geolocator.getPositionStream() starts
    → Every 10m movement: _onLocationUpdate() called
      → Creates GpsPoint object
      → Saves to DatabaseHelper
      → Updates _routePoints and _totalDistance
    → User ends patrol
    → stopTracking()
    → Returns total distance to UI
```

**2. DatabaseHelper** (`database_helper.dart`)
```dart
Purpose: All local SQLite database operations

Architecture Pattern: Singleton
  static final DatabaseHelper instance = DatabaseHelper._init();

Database Schema:
  patrols table:
    - id: INTEGER PRIMARY KEY
    - start_time: TEXT (ISO8601)
    - end_time: TEXT (nullable)
    - total_distance: REAL (nullable)
    - weather: TEXT (nullable)
    - notes: TEXT (nullable)
    - sync_status: TEXT ('pending' or 'synced')
    - server_id: INTEGER (nullable, ID on backend)

  observations table:
    - id: INTEGER PRIMARY KEY
    - patrol_id: INTEGER (foreign key)
    - species: TEXT
    - count: INTEGER
    - notes: TEXT (nullable)
    - latitude: REAL
    - longitude: REAL
    - timestamp: TEXT (ISO8601)
    - condition: TEXT (nullable)
    - photo_path: TEXT (nullable, local file path)
    - server_id: INTEGER (nullable)

  gps_points table:
    - id: INTEGER PRIMARY KEY
    - patrol_id: INTEGER (foreign key)
    - latitude: REAL
    - longitude: REAL
    - timestamp: TEXT (ISO8601)
    - accuracy: REAL
    - altitude: REAL
    - speed: REAL

Key Methods:
  // Patrol operations
  Future<int> createPatrol(Patrol patrol) → Returns new patrol ID
  Future<Patrol?> getPatrol(int id) → Fetch single patrol
  Future<List<Patrol>> getAllPatrols() → All patrols, sorted by date
  Future<void> updatePatrol(Patrol patrol) → Update fields
  Future<void> deletePatrol(int id) → Cascade delete observations/GPS

  // Observation operations
  Future<int> createObservation(Observation obs) → Returns new obs ID
  Future<List<Observation>> getObservationsForPatrol(int patrolId)
  Future<void> deleteObservation(int id)

  // GPS operations
  Future<int> createGpsPoint(GpsPoint point)
  Future<List<GpsPoint>> getGpsPointsForPatrol(int patrolId)

Why Singleton?
  - Only one database connection needed
  - Shared across entire app
  - Prevents database locking issues
```

**3. ApiService** (`api_service.dart`)
```dart
Purpose: Communicate with backend FastAPI server

Architecture Pattern: Singleton
  static final ApiService instance = ApiService._init();

Configuration:
  baseUrl = 'http://localhost:8000/api/v1'
    (Change to IP address for real device testing)

Key Methods:
  Future<bool> checkConnection()
    → GET /health
    → Returns true if backend is reachable

  Future<int?> createPatrol(Patrol patrol)
    → POST /api/v1/patrols/
    → Sends patrol JSON
    → Returns server-assigned patrol ID

  Future<bool> uploadGpsPoints(int serverPatrolId, List<GpsPoint> points)
    → POST /api/v1/patrols/{id}/gps
    → Bulk upload GPS points
    → Returns success/failure

  Future<String?> uploadPhoto(File photo)
    → POST /api/v1/photos/upload
    → Multipart form upload
    → Returns uploaded filename on server

  Future<bool> createObservations(int serverPatrolId, List<Observation> observations)
    → POST /api/v1/observations/bulk
    → Sends all observations for a patrol
    → Includes photo filenames (not the files themselves)

  Future<bool> deletePatrol(int serverPatrolId)
    → DELETE /api/v1/patrols/{id}
    → Deletes from backend + associated photos

Error Handling:
  - All methods catch exceptions
  - Return null/false on failure
  - Log errors to console
  - UI handles failures gracefully
```

**4. SyncService** (`sync_service.dart`)
```dart
Purpose: Sync local data to backend server

Architecture Pattern: Singleton
  static final SyncService instance = SyncService._init();

Key Method:
  Future<SyncResult> syncAllPendingPatrols()
    1. Get all patrols with syncStatus = 'pending'
    2. For each patrol:
       a. Check if backend is reachable (ApiService.checkConnection)
       b. Create patrol on server → get server_id
       c. Upload all GPS points for this patrol
       d. Upload all observation photos
       e. Upload all observations with photo filenames
       f. Update local patrol: server_id, syncStatus = 'synced'
    3. Return SyncResult with success/failure counts

Sync Strategy (Offline-First):
  - All data saved locally FIRST
  - Sync happens AFTER (user-triggered or auto)
  - If sync fails, data remains local with status 'pending'
  - User can keep working offline
  - Next sync attempt will retry pending patrols

SyncResult class:
  {
    totalPatrols: int,
    syncedPatrols: int,
    failedPatrols: int,
    message: String
  }
```

**5. ConnectivityService** (`connectivity_service.dart`)
```dart
Purpose: Monitor network connectivity changes

Architecture Pattern: Singleton
  static final ConnectivityService instance = ConnectivityService._init();

Key Methods:
  Future<bool> checkConnectivity()
    → Returns true if WiFi/cellular connected

  void startMonitoring(Function(bool) onConnectionChange)
    → Listens to connectivity changes
    → Calls callback when offline→online or online→offline
    → Used by Dashboard to trigger auto-sync

  void stopMonitoring()
    → Cancel stream subscription

Auto-Sync Logic (in DashboardScreen):
  ConnectivityService.startMonitoring((isConnected) {
    if (isConnected && !_wasConnected) {
      // Connection restored - trigger auto-sync
      _autoSyncOnConnectionRestore();
    }
  });
```

**6. SpeciesService** (`species_service.dart`)
```dart
Purpose: Load and cache bird species list

Architecture Pattern: Singleton with caching
  static final SpeciesService instance = SpeciesService._init();
  List<Species>? _cachedSpecies;  // Cached in memory

Key Method:
  Future<List<Species>> loadSpecies()
    1. If already cached → return immediately
    2. Load CSV from assets/data/bird-species-list.csv
    3. Parse CSV (188 species)
    4. Sort alphabetically
    5. Add "Unknown / Unidentified" at top
    6. Cache in memory
    7. Return list

Performance Optimization:
  - Loaded once when patrol starts (background)
  - Cached for entire app lifetime
  - AddObservationScreen uses cached data (no freeze)

CSV Format:
  Common Name, Category
  Yellow-eyed Penguin / Hoiho, penguin
  Little Penguin / Kororā, penguin
  ...
```

---

### 💾 LAYER 3: DATA LAYER

#### A. Local Storage (SQLite)
**Location:** Device filesystem (managed by `sqflite` package)

```
Database File Location:
  iOS: /Users/[user]/Library/Developer/CoreSimulator/[device]/data/Containers/Data/Application/[app]/Documents/beach_patrol.db
  Android: /data/data/com.example.beach_patrol_app/databases/beach_patrol.db

Why SQLite?
  ✓ Works offline
  ✓ Fast queries
  ✓ ACID transactions (data integrity)
  ✓ No server required
  ✓ Perfect for mobile apps

Database Operations Flow:
  User action (e.g., "End Patrol")
    → UI calls DatabaseHelper.updatePatrol(patrol)
    → DatabaseHelper executes SQL:
        UPDATE patrols SET end_time=?, total_distance=? WHERE id=?
    → SQLite writes to disk
    → Returns success to UI
```

#### B. Backend Server (FastAPI + SQLite)
**Location:** `backend/app/`

```
Backend Architecture:

┌─────────────────────────────────────────┐
│         FastAPI Application             │
│              (main.py)                  │
└─────────────────────────────────────────┘
                  ↓
┌─────────────────────────────────────────┐
│        API Routers (Endpoints)          │
│  /patrols, /observations, /gps, /photos│
└─────────────────────────────────────────┘
                  ↓
┌─────────────────────────────────────────┐
│       Pydantic Schemas (Validation)     │
│    PatrolCreate, ObservationCreate, etc │
└─────────────────────────────────────────┘
                  ↓
┌─────────────────────────────────────────┐
│    SQLAlchemy Models (ORM)              │
│    Patrol, Observation, GpsPoint models │
└─────────────────────────────────────────┘
                  ↓
┌─────────────────────────────────────────┐
│         SQLite Database                 │
│       (beach_patrol.db)                 │
└─────────────────────────────────────────┘
```

**Backend Components:**

**1. main.py** - FastAPI app setup
```python
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.routers import patrols, observations, gps, photos

app = FastAPI(title="Beach Patrol API")

# Enable CORS for mobile app
app.add_middleware(CORSMiddleware, ...)

# Register routes
app.include_router(patrols.router)
app.include_router(observations.router)
app.include_router(gps.router)
app.include_router(photos.router)

@app.get("/health")
def health_check():
    return {"status": "ok"}
```

**2. models.py** - SQLAlchemy ORM models
```python
class Patrol(Base):
    __tablename__ = "patrols"

    id = Column(Integer, primary_key=True)
    start_time = Column(DateTime, nullable=False)
    end_time = Column(DateTime, nullable=True)
    total_distance = Column(Float, nullable=True)
    weather = Column(String, nullable=True)
    notes = Column(Text, nullable=True)

    # Relationships
    observations = relationship("Observation", back_populates="patrol", cascade="all, delete-orphan")
    gps_points = relationship("GpsPoint", back_populates="patrol", cascade="all, delete-orphan")

What is ORM?
  - Object Relational Mapping
  - Write Python code instead of SQL
  - Example:
      patrol = Patrol(start_time=datetime.now())
      db.add(patrol)
      db.commit()
    Instead of:
      INSERT INTO patrols (start_time) VALUES ('2026-01-14T09:00:00')
```

**3. schemas.py** - Pydantic validation
```python
class PatrolCreate(BaseModel):
    start_time: datetime
    weather: Optional[str] = None
    notes: Optional[str] = None

class ObservationCreate(BaseModel):
    patrol_id: int
    species: str
    count: int = Field(ge=1)  # Must be >= 1
    latitude: float
    longitude: float
    timestamp: datetime
    condition: Optional[str] = None
    photo_filename: Optional[str] = None

What is Pydantic?
  - Validates incoming data automatically
  - If user sends invalid data (e.g., count = -5)
    → FastAPI returns 422 error automatically
  - Converts types (e.g., "2026-01-14" → datetime object)
```

**4. routers/patrols.py** - Patrol endpoints
```python
@router.post("/", response_model=PatrolResponse, status_code=201)
def create_patrol(patrol: PatrolCreate, db: Session = Depends(get_db)):
    """Create a new patrol"""
    db_patrol = Patrol(**patrol.dict())
    db.add(db_patrol)
    db.commit()
    db.refresh(db_patrol)
    return db_patrol

@router.delete("/{patrol_id}", status_code=204)
def delete_patrol(patrol_id: int, db: Session = Depends(get_db)):
    """Delete a patrol and all associated data"""
    patrol = db.query(Patrol).filter(Patrol.id == patrol_id).first()
    if not patrol:
        raise HTTPException(status_code=404, detail="Patrol not found")

    # Delete associated photos from filesystem
    for obs in patrol.observations:
        if obs.photo_filename:
            photo_path = Path(f"uploads/photos/{obs.photo_filename}")
            if photo_path.exists():
                photo_path.unlink()

    db.delete(patrol)  # Cascade deletes observations and GPS points
    db.commit()
    return Response(status_code=204)
```

**5. routers/photos.py** - Photo upload
```python
@router.post("/upload")
async def upload_photo(file: UploadFile = File(...)):
    """Upload a photo and return the filename"""
    # Generate unique filename
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    unique_id = int(time.time() * 1000)
    extension = Path(file.filename).suffix
    filename = f"{timestamp}_{unique_id}{extension}"

    # Save to uploads/photos/
    file_path = Path("uploads/photos") / filename
    file_path.parent.mkdir(parents=True, exist_ok=True)

    with open(file_path, "wb") as f:
        content = await file.read()
        f.write(content)

    return {"filename": filename}
```

---

## 4. Complete Data Flow Examples

### Example 1: User Records a Bird Observation

```
[1] USER INTERACTION (Presentation Layer)
  └─ User taps "Add Observation" button in ActivePatrolScreen
     └─ Navigator.push() → AddObservationScreen

[2] UI SETUP (Presentation Layer)
  └─ AddObservationScreen.initState()
     └─ Calls SpeciesService.loadSpecies()
        └─ Returns cached list (188 species) - NO FREEZE!

[3] USER FILLS FORM (Presentation Layer)
  └─ User taps "Take Photo"
     └─ ImagePicker.pickImage(source: camera)
        └─ Opens device camera
        └─ Returns XFile (temporary photo)
  └─ User selects species: "Yellow-eyed Penguin / Hoiho"
  └─ User enters count: 2
  └─ User selects condition: "Fresh"
  └─ User adds notes: "Found on south beach"
  └─ GPS coordinates auto-filled from patrol's current location

[4] SAVE OBSERVATION (Presentation + Business Logic Layers)
  └─ User taps "Save"
     └─ AddObservationScreen._saveObservation()
        └─ Validates form
        └─ Copies photo to permanent storage:
            File tempPhoto = File(_capturedImage!.path)
            Directory appDir = await getApplicationDocumentsDirectory()
            String photoPath = '${appDir.path}/photos/${timestamp}_${uniqueId}.jpg'
            await tempPhoto.copy(photoPath)

        └─ Creates Observation object:
            Observation obs = Observation(
              patrolId: widget.patrolId,
              species: "Yellow-eyed Penguin / Hoiho",
              count: 2,
              latitude: 41.2865,
              longitude: 174.7762,
              timestamp: DateTime.now(),
              condition: "Fresh",
              photoPath: photoPath,
              notes: "Found on south beach"
            )

        └─ Calls DatabaseHelper.instance.createObservation(obs)

[5] DATABASE WRITE (Data Layer)
  └─ DatabaseHelper.createObservation(obs)
     └─ Executes SQL:
         INSERT INTO observations
         (patrol_id, species, count, latitude, longitude, timestamp, condition, photo_path, notes)
         VALUES (5, 'Yellow-eyed Penguin / Hoiho', 2, 41.2865, 174.7762, '2026-01-14T10:30:00', 'Fresh', '/path/to/photo.jpg', 'Found on south beach')

     └─ Returns observation ID: 42
     └─ Returns to AddObservationScreen

[6] UI UPDATE (Presentation Layer)
  └─ Navigator.pop(context, savedObservation)
     └─ Returns to ActivePatrolScreen
        └─ ActivePatrolScreen rebuilds with new observation
           └─ Shows green marker on map at observation location
           └─ Updates observation count in stats overlay

[7] SYNC TO SERVER (Later, when patrol ends or user manually syncs)
  └─ User ends patrol → SyncService.syncAllPendingPatrols()
     └─ 1. ApiService.createPatrol(patrol) → Returns serverPatrolId = 7
     └─ 2. ApiService.uploadPhoto(File(photoPath))
            → POST multipart/form-data
            → Server saves to uploads/photos/
            → Returns filename: "20260114_103000_1768334000000.jpg"

     └─ 3. ApiService.createObservations(7, [obs])
            → POST /api/v1/observations/bulk
            → Body: {
                "patrol_id": 7,
                "observations": [
                  {
                    "species": "Yellow-eyed Penguin / Hoiho",
                    "count": 2,
                    "latitude": 41.2865,
                    "longitude": 174.7762,
                    "timestamp": "2026-01-14T10:30:00",
                    "condition": "Fresh",
                    "photo_filename": "20260114_103000_1768334000000.jpg",
                    "notes": "Found on south beach"
                  }
                ]
              }
            → Server validates with Pydantic
            → Server saves to backend database
            → Returns 201 Created

     └─ 4. Update local database:
            UPDATE patrols SET sync_status='synced', server_id=7 WHERE id=5
            UPDATE observations SET server_id=99 WHERE id=42

     └─ 5. Show success message in UI

RESULT: Observation stored locally + synced to server + visible on map
```

### Example 2: App Goes Offline → Online (Auto-Sync)

```
[SCENARIO: User is on beach with no signal]

[1] USER CREATES PATROL
  └─ Dashboard: User taps "Start Patrol"
     └─ Creates patrol in local DB with syncStatus = 'pending'
     └─ GPS tracking starts
     └─ No internet - that's OK! App still works.

[2] USER RECORDS 3 OBSERVATIONS
  └─ Each observation saved to local DB
     └─ Photos saved to device storage
     └─ All data on device, syncStatus = 'pending'

[3] USER ENDS PATROL
  └─ Patrol endTime saved to local DB
     └─ Total distance calculated
     └─ Returns to Dashboard
     └─ Patrol shows orange cloud icon (pending sync)

[4] CONNECTIVITY SERVICE MONITORING
  └─ DashboardScreen has listener:
     ConnectivityService.instance.startMonitoring((isConnected) {
       if (isConnected && !_wasConnected) {
         // Connection restored!
         _autoSyncOnConnectionRestore();
       }
     });

[5] USER GETS BACK TO PARKING LOT (WiFi Available)
  └─ Phone detects WiFi connection
     └─ ConnectivityService fires callback
        └─ DashboardScreen._autoSyncOnConnectionRestore()
           └─ Shows blue SnackBar: "Auto-syncing 1 patrol(s)..."
           └─ Calls SyncService.instance.syncAllPendingPatrols()

[6] SYNC PROCESS
  └─ SyncService queries local DB:
     SELECT * FROM patrols WHERE sync_status = 'pending'
     └─ Found 1 patrol (ID: 8)

  └─ For each patrol:
     a) Create patrol on server → serverPatrolId = 15
     b) Upload 47 GPS points → Success
     c) Upload 3 observation photos → Success
     d) Upload 3 observations → Success
     e) Update local DB:
        UPDATE patrols SET sync_status='synced', server_id=15 WHERE id=8

  └─ Returns SyncResult:
     {
       totalPatrols: 1,
       syncedPatrols: 1,
       failedPatrols: 0,
       message: "Successfully synced 1 patrol(s)"
     }

[7] UI UPDATE
  └─ Dashboard reloads patrol list
     └─ Patrol now shows green cloud icon (synced)
     └─ Shows green SnackBar: "Successfully synced 1 patrol(s)"

RESULT: Data automatically synced when connection restored
```

---

## 5. Key Architecture Decisions & Rationale

### Why Offline-First?
```
Problem: Beach patrols happen in remote areas with no cell signal
Solution:
  ✓ All data saved locally FIRST (SQLite)
  ✓ Sync to server LATER (when connection available)
  ✓ User never blocked by network issues
  ✓ Data never lost

Implementation:
  - Every create/update goes to local DB immediately
  - Sync happens asynchronously (background)
  - UI shows sync status (pending/synced)
```

### Why Singleton Services?
```
Problem: Multiple instances would cause issues
  - Multiple GPS streams
  - Multiple database connections
  - Race conditions

Solution: Singleton pattern
  static final GpsService instance = GpsService._init();
  GpsService._init();  // Private constructor

Benefits:
  ✓ One instance across entire app
  ✓ Shared state (e.g., species cache)
  ✓ No duplicate work (e.g., loading species twice)
  ✓ Easy to access: GpsService.instance.startTracking()
```

### Why Provider for State Management?
```
Used for: GpsService dependency injection

ActivePatrolScreen needs GpsService:
  final gpsService = context.read<GpsService>();
  await gpsService.startTracking(patrolId);

Setup in main.dart:
  runApp(
    MultiProvider(
      providers: [
        Provider<GpsService>(create: (_) => GpsService.instance),
      ],
      child: MyApp(),
    ),
  );

Alternative: Could pass GpsService through constructors
  ✗ Every screen would need it in constructor
  ✗ Messy, lots of passing around
  ✓ Provider makes it available anywhere
```

### Why FastAPI for Backend?
```
Alternatives Considered:
  - Node.js/Express: Good, but Python easier for data processing
  - Django: Too heavy, built-in admin overkill
  - Flask: Similar, but FastAPI has better performance

FastAPI Advantages:
  ✓ Automatic API documentation (Swagger UI)
  ✓ Built-in data validation (Pydantic)
  ✓ Type hints (catches bugs early)
  ✓ Async support (handles many uploads simultaneously)
  ✓ Easy to deploy
```

### Why OpenStreetMap Instead of Google Maps?
```
Comparison:
  Google Maps:
    ✗ Requires API key
    ✗ Requires billing account
    ✗ Has usage quotas
    ✗ Commercial restrictions

  OpenStreetMap:
    ✓ Completely free
    ✓ No API key needed
    ✓ No quotas
    ✓ Open data
    ✓ Good coverage in New Zealand

Trade-off:
  - OSM tiles load slightly slower
  - But: No cost, no setup, works offline (with cache)
```

---

## 6. Performance Optimizations Explained

### 1. Species List Preloading
```
Problem:
  First observation took 2-3 seconds to open (freeze)

Cause:
  Loading 188 species from CSV when screen opens

Solution:
  Load species in background when patrol STARTS:
    // In ActivePatrolScreen._startPatrol()
    SpeciesService.instance.loadSpecies();  // Fire and forget

  Cache in memory:
    class SpeciesService {
      List<Species>? _cachedSpecies;  // Stays in RAM
    }

Result:
  ✓ First observation opens instantly
  ✓ No UI freeze
  ✓ Data loaded while user is setting up to patrol
```

### 2. GPS Accuracy Filtering
```
Problem:
  Indoor GPS readings create wild, inaccurate routes

Cause:
  GPS struggles indoors (bounces off buildings)
  Accuracy can be 100-500 meters off

Solution:
  Filter out low-accuracy points:
    if (position.accuracy > 30.0) {
      return;  // Don't save this point
    }

Result:
  ✓ Cleaner routes
  ✓ More accurate distance calculations
  ✓ Less database writes (better performance)
```

### 3. Map Update Throttling
```
Problem:
  Original: Map updated every 3 seconds → laggy

Cause:
  - Database query for GPS points
  - Map redraw with polyline
  - Marker updates
  = Too frequent, UI stutters

Solution:
  Reduce to 10-second intervals:
    Timer.periodic(const Duration(seconds: 10), ...)

Result:
  ✓ Smooth UI
  ✓ Still feels "real-time"
  ✓ Better battery life
```

### 4. No Constant Camera Recentering
```
Problem:
  Original: Camera moved to current location every update
  Result: Jarring, user loses context

Solution:
  Only center camera on patrol start:
    // Initial setup
    _mapController.move(_currentLocation!, 17.0);

    // During updates: Just update marker position, don't move camera
    setState(() {
      _currentLocation = newLocation;
      // No camera movement
    });

Result:
  ✓ User can pan/zoom to see full route
  ✓ Less disorienting
  ✓ Better UX
```

---

## 7. Error Handling Strategy

### Philosophy: Fail Gracefully
```
Rule: NEVER crash the app. Always handle errors.

Levels of Error Handling:

1. Try-Catch in Services
   try {
     await ApiService.instance.createPatrol(patrol);
   } catch (e) {
     print('Error: $e');
     return null;  // Return null/false on failure
   }

2. Null Checks in UI
   final result = await SyncService.instance.syncAllPendingPatrols();
   if (result.failedPatrols > 0) {
     // Show warning, but continue
   }

3. User Feedback
   if (!success) {
     ScaffoldMessenger.of(context).showSnackBar(
       SnackBar(content: Text('Could not sync. Data saved locally.')),
     );
   }

4. Fallback Data
   class SpeciesService {
     List<Species> _getFallbackSpecies() {
       // If CSV fails, return hardcoded common species
       return [Species(commonName: 'Unknown'), ...];
     }
   }
```

---

## 8. Security Considerations

### Current State (Development)
```
⚠️  No authentication (any device can upload)
⚠️  No HTTPS (data sent in plain text)
⚠️  No API keys
⚠️  Photos publicly accessible

This is OK for testing/development.
```

### Production Requirements (Future)
```
Must Add:
  1. User Authentication
     - Login screen
     - JWT tokens
     - User accounts in backend

  2. HTTPS
     - SSL certificates
     - Encrypted data transmission

  3. API Keys
     - Each device has unique key
     - Rate limiting

  4. Photo Access Control
     - Photos not in public folder
     - Require authentication to view

  5. Input Validation
     - Server-side validation (already have with Pydantic)
     - Rate limiting on uploads
     - File size limits
```

---

## 9. Testing Strategy

### Manual Testing Checklist
```
□ Start patrol → GPS tracking starts
□ Add observation with photo → saves locally
□ Add observation without photo → saves locally
□ End patrol → calculates distance correctly
□ View patrol details → shows route and markers
□ Delete patrol → removes from local DB
□ Sync patrol → uploads to server
□ Sync with no internet → shows error, keeps local data
□ Turn off WiFi during patrol → patrol continues working
□ Turn on WiFi → auto-syncs pending patrols
□ Tap observation marker → shows observation details
```

### Key Test Scenarios
```
1. Offline Workflow
   - Airplane mode ON
   - Create patrol, add observations
   - End patrol
   - Verify data in local DB
   - Airplane mode OFF
   - Verify auto-sync works

2. Poor GPS Signal
   - Test indoors
   - Verify inaccurate points filtered out
   - Verify app doesn't freeze

3. Large Photo Uploads
   - Take 10 high-res photos
   - Verify all upload successfully
   - Check backend storage

4. Database Integrity
   - Delete patrol with observations
   - Verify observations deleted (cascade)
   - Verify photos deleted from filesystem
```

---

## 10. Deployment Architecture

### Development (Current)
```
┌─────────────────────┐          ┌─────────────────────┐
│   iPhone (Real)     │          │   Mac (Local)       │
│                     │          │                     │
│  Beach Patrol App   │  <---->  │  FastAPI Server     │
│  SQLite (local)     │  WiFi    │  :8000              │
│                     │          │  SQLite (server)    │
└─────────────────────┘          └─────────────────────┘
     192.168.8.64                      192.168.8.65
```

### Production (Future)
```
┌─────────────────────┐          ┌─────────────────────┐
│  Mobile Devices     │          │   Cloud Server      │
│  (iOS/Android)      │          │   (AWS/Azure/GCP)   │
│                     │  HTTPS   │                     │
│  Beach Patrol App   │  <---->  │  FastAPI API        │
│  SQLite (local)     │  4G/5G   │  PostgreSQL (DB)    │
│                     │          │  S3 (Photo Storage) │
└─────────────────────┘          └─────────────────────┘
        Various                     https://api.example.com
```

---

## Summary: The Complete Picture

```
USER TAPS SCREEN
       ↓
┌──────────────────────────────────────────────────────┐
│ PRESENTATION LAYER (lib/screens/)                    │
│  - Renders UI with Flutter widgets                  │
│  - Handles user input                                │
│  - NO business logic                                 │
└──────────────────────────────────────────────────────┘
       ↓ calls methods on ↓
┌──────────────────────────────────────────────────────┐
│ BUSINESS LOGIC LAYER (lib/services/)                 │
│  - GpsService: GPS tracking logic                   │
│  - DatabaseHelper: Local CRUD operations             │
│  - ApiService: HTTP requests to backend              │
│  - SyncService: Orchestrates sync                    │
│  - ConnectivityService: Monitors network             │
│  - SpeciesService: Manages bird species data         │
└──────────────────────────────────────────────────────┘
       ↓ reads/writes data ↓
┌──────────────────────────────────────────────────────┐
│ DATA LAYER                                            │
│  ┌─────────────────────┐    ┌──────────────────────┐│
│  │  LOCAL (Device)     │    │  REMOTE (Server)     ││
│  │  - SQLite DB        │    │  - FastAPI Backend   ││
│  │  - Photos on disk   │    │  - SQLite DB         ││
│  │  - Offline-first    │    │  - Photos in uploads/││
│  └─────────────────────┘    └──────────────────────┘│
│           ↑                            ↑             │
│           └────── Syncs when online ───┘             │
└──────────────────────────────────────────────────────┘

Key Principle: OFFLINE-FIRST
  1. All actions work locally first
  2. Sync to server when possible
  3. User never blocked by network
  4. Data integrity maintained
```

---

End of Architecture Documentation
