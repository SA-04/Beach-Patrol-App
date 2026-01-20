# Beach Patrol API Documentation

## Base URL
```
http://localhost:8000
```

## Overview
RESTful API for the Beach Patrol mobile application. Handles patrol data submission, bird observations, GPS tracking data, and photo uploads.

---

## Endpoints

### Health Check

#### GET `/health`
Check if the API server is running.

**Response:**
```json
{
  "status": "healthy"
}
```

**Status Codes:**
- `200 OK` - Server is running

---

## Patrols

### Create Patrol

#### POST `/api/v1/patrols/`
Create a new patrol record.

**Request Body:**
```json
{
  "start_time": "2026-01-11T10:30:00",
  "end_time": "2026-01-11T12:45:00",
  "total_distance": 2.5,
  "weather": "Sunny",
  "beach_conditions": "Clean, moderate waves",
  "notes": "Observed increased activity near northern section"
}
```

**Fields:**
- `start_time` (string, required) - ISO 8601 datetime when patrol started
- `end_time` (string, optional) - ISO 8601 datetime when patrol ended
- `total_distance` (float, optional) - Total distance traveled in kilometers
- `weather` (string, optional) - Weather conditions during patrol
- `beach_conditions` (string, optional) - Beach condition notes
- `notes` (string, optional) - General patrol notes

**Response:**
```json
{
  "id": 1,
  "start_time": "2026-01-11T10:30:00",
  "end_time": "2026-01-11T12:45:00",
  "total_distance": 2.5,
  "weather": "Sunny",
  "beach_conditions": "Clean, moderate waves",
  "notes": "Observed increased activity near northern section"
}
```

**Status Codes:**
- `201 Created` - Patrol successfully created
- `400 Bad Request` - Invalid request data

---

### Get Patrol

#### GET `/api/v1/patrols/{patrol_id}`
Retrieve details of a specific patrol.

**Path Parameters:**
- `patrol_id` (integer, required) - ID of the patrol

**Response:**
```json
{
  "id": 1,
  "start_time": "2026-01-11T10:30:00",
  "end_time": "2026-01-11T12:45:00",
  "total_distance": 2.5,
  "weather": "Sunny",
  "beach_conditions": "Clean, moderate waves",
  "notes": "Observed increased activity near northern section"
}
```

**Status Codes:**
- `200 OK` - Patrol found and returned
- `404 Not Found` - Patrol ID does not exist

---

### Delete Patrol

#### DELETE `/api/v1/patrols/{patrol_id}`
Delete a patrol and all associated data (GPS points, observations, and photos).

**Path Parameters:**
- `patrol_id` (integer, required) - ID of the patrol to delete

**Behavior:**
- Deletes the patrol record
- Cascades to delete all associated GPS points
- Cascades to delete all associated observations
- Deletes all associated photo files from the filesystem

**Response:**
- No content returned

**Status Codes:**
- `204 No Content` - Patrol successfully deleted
- `404 Not Found` - Patrol ID does not exist

---

### Upload GPS Points

#### POST `/api/v1/patrols/{patrol_id}/gps`
Upload GPS tracking points for a patrol.

**Path Parameters:**
- `patrol_id` (integer, required) - ID of the patrol

**Request Body:**
```json
{
  "gps_points": [
    {
      "latitude": -41.286506,
      "longitude": 174.776217,
      "timestamp": "2026-01-11T10:30:15",
      "accuracy": 5.0
    },
    {
      "latitude": -41.286789,
      "longitude": 174.776543,
      "timestamp": "2026-01-11T10:31:20",
      "accuracy": 4.5
    }
  ]
}
```

**Fields:**
- `gps_points` (array, required) - Array of GPS point objects
  - `latitude` (float, required) - Latitude coordinate
  - `longitude` (float, required) - Longitude coordinate
  - `timestamp` (string, required) - ISO 8601 datetime when point was recorded
  - `accuracy` (float, optional) - GPS accuracy in meters

**Response:**
```json
{
  "message": "GPS points uploaded successfully",
  "count": 2
}
```

**Status Codes:**
- `201 Created` - GPS points successfully uploaded
- `404 Not Found` - Patrol ID does not exist

---

## Observations

### Upload Observations (Bulk)

#### POST `/api/v1/observations/bulk`
Upload multiple bird observations for a patrol.

**Request Body:**
```json
{
  "patrol_id": 1,
  "observations": [
    {
      "species": "Yellow-eyed Penguin / Hoiho",
      "count": 2,
      "condition": "Alive",
      "notes": "Healthy pair observed near rocks",
      "latitude": -41.286789,
      "longitude": 174.776543,
      "timestamp": "2026-01-11T11:15:00",
      "photo_path": "20260111_111500_1768127691978.jpg"
    },
    {
      "species": "Little Blue Penguin / Kororā",
      "count": 1,
      "condition": "Dead",
      "notes": "Recent mortality, no visible injuries",
      "latitude": -41.287123,
      "longitude": 174.776891,
      "timestamp": "2026-01-11T11:45:00",
      "photo_path": "20260111_114500_1768127636415.jpg"
    }
  ]
}
```

**Fields:**
- `patrol_id` (integer, required) - ID of the patrol
- `observations` (array, required) - Array of observation objects
  - `species` (string, required) - Common name of the bird species
  - `count` (integer, required) - Number of birds observed
  - `condition` (string, optional) - Condition of the bird(s): "Alive", "Dead", "Injured"
  - `notes` (string, optional) - Additional observation notes
  - `latitude` (float, required) - Latitude where observation was made
  - `longitude` (float, required) - Longitude where observation was made
  - `timestamp` (string, required) - ISO 8601 datetime of observation
  - `photo_path` (string, optional) - Filename of associated photo (upload photo separately first)

**Response:**
```json
{
  "message": "Observations uploaded successfully",
  "count": 2
}
```

**Status Codes:**
- `201 Created` - Observations successfully uploaded
- `400 Bad Request` - Invalid request data

---

## Photos

### Upload Photo

#### POST `/api/v1/photos/upload`
Upload a photo file.

**Request:**
- Content-Type: `multipart/form-data`
- Field name: `file`
- Supported formats: JPEG, PNG

**Example (curl):**
```bash
curl -X POST http://localhost:8000/api/v1/photos/upload \
  -F "file=@/path/to/photo.jpg"
```

**Response:**
```json
{
  "filename": "20260111_111500_1768127691978.jpg",
  "path": "uploads/photos/20260111_111500_1768127691978.jpg",
  "size": 1184547,
  "content_type": "image/jpeg"
}
```

**Fields:**
- `filename` (string) - Timestamped filename assigned by server
- `path` (string) - Relative path where photo is stored on server
- `size` (integer) - File size in bytes
- `content_type` (string) - MIME type of the uploaded file

**Status Codes:**
- `200 OK` - Photo successfully uploaded
- `400 Bad Request` - Invalid file type (only JPEG/PNG allowed)

**Notes:**
- Photos are automatically timestamped with format: `YYYYMMDD_HHMMSS_originalfilename.jpg`
- Use the returned `filename` when creating observations
- Maximum file size: No explicit limit set (consider adding in production)

---

## Complete Workflow Example

### 1. Start Patrol
User starts a new patrol in the mobile app. GPS tracking begins.

### 2. Record Observations
User takes photos and records bird observations during patrol.

### 3. End Patrol
User ends patrol. GPS tracking stops. Total distance is calculated.

### 4. Upload Data (Sync)

**Step 1: Create Patrol**
```bash
POST /api/v1/patrols/
{
  "start_time": "2026-01-11T10:30:00",
  "end_time": "2026-01-11T12:45:00",
  "total_distance": 2.5,
  "weather": "Sunny"
}
# Returns: patrol_id = 1
```

**Step 2: Upload GPS Route**
```bash
POST /api/v1/patrols/1/gps
{
  "gps_points": [
    {"latitude": -41.286506, "longitude": 174.776217, "timestamp": "2026-01-11T10:30:15"},
    {"latitude": -41.286789, "longitude": 174.776543, "timestamp": "2026-01-11T10:31:20"}
  ]
}
```

**Step 3: Upload Photos**
```bash
POST /api/v1/photos/upload
# Upload file: observation_photo_1.jpg
# Returns: {"filename": "20260111_111500_1768127691978.jpg"}

POST /api/v1/photos/upload
# Upload file: observation_photo_2.jpg
# Returns: {"filename": "20260111_114500_1768127636415.jpg"}
```

**Step 4: Upload Observations**
```bash
POST /api/v1/observations/bulk
{
  "patrol_id": 1,
  "observations": [
    {
      "species": "Yellow-eyed Penguin / Hoiho",
      "count": 2,
      "photo_path": "20260111_111500_1768127691978.jpg",
      "latitude": -41.286789,
      "longitude": 174.776543,
      "timestamp": "2026-01-11T11:15:00"
    }
  ]
}
```

### 5. Delete Patrol (if needed)
```bash
DELETE /api/v1/patrols/1
# Deletes patrol, GPS points, observations, and photo files
```

---

## Database Schema

### Patrols Table
```sql
CREATE TABLE patrols (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    start_time TEXT NOT NULL,
    end_time TEXT,
    total_distance REAL,
    weather TEXT,
    beach_conditions TEXT,
    notes TEXT
)
```

### GPS Points Table
```sql
CREATE TABLE gps_points (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    patrol_id INTEGER NOT NULL,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    timestamp TEXT NOT NULL,
    accuracy REAL,
    FOREIGN KEY (patrol_id) REFERENCES patrols(id) ON DELETE CASCADE
)
```

### Observations Table
```sql
CREATE TABLE observations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    patrol_id INTEGER NOT NULL,
    species TEXT NOT NULL,
    count INTEGER NOT NULL,
    condition TEXT,
    notes TEXT,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    timestamp TEXT NOT NULL,
    photo_path TEXT,
    FOREIGN KEY (patrol_id) REFERENCES patrols(id) ON DELETE CASCADE
)
```

---

## Error Responses

All endpoints may return error responses in the following format:

```json
{
  "detail": "Error message describing what went wrong"
}
```

**Common Status Codes:**
- `400 Bad Request` - Invalid input data
- `404 Not Found` - Resource not found
- `500 Internal Server Error` - Server error

---

## Running the Server

### Start Server
```bash
cd backend
source venv/bin/activate  # Activate virtual environment
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### Server URL
- Local: `http://localhost:8000`
- Network: `http://<your-ip>:8000`

### Interactive API Docs
Once the server is running, view interactive documentation at:
- Swagger UI: `http://localhost:8000/docs`
- ReDoc: `http://localhost:8000/redoc`

---

## Notes for Production

1. **Authentication**: Currently no authentication. Add JWT or API key authentication before deploying.
2. **File Size Limits**: Add maximum file size limits for photo uploads.
3. **Rate Limiting**: Implement rate limiting to prevent abuse.
4. **HTTPS**: Use HTTPS in production for secure data transmission.
5. **Database**: Consider migrating from SQLite to PostgreSQL for production.
6. **File Storage**: Consider using cloud storage (S3, GCS) instead of local filesystem for photos.
7. **Validation**: Add more robust input validation and sanitization.
8. **Error Handling**: Implement comprehensive error logging and monitoring.
