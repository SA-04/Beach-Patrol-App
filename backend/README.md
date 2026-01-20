# Beach Patrol API

Backend API for the Beach Patrol mobile application.

## Setup

1. Create a virtual environment:
```bash
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
```

2. Install dependencies:
```bash
pip install -r requirements.txt
```

3. Create environment file:
```bash
cp .env.example .env
```

4. Initialize the database:
```bash
python -c "from app.database import Base, engine; from app.models import Patrol, GpsPoint, Observation; Base.metadata.create_all(bind=engine)"
```

## Running the Server

Development mode:
```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

The API will be available at: http://localhost:8000

API documentation: http://localhost:8000/docs

## API Endpoints

### Patrols
- `POST /api/v1/patrols/` - Create a new patrol
- `GET /api/v1/patrols/` - List all patrols
- `GET /api/v1/patrols/{patrol_id}` - Get patrol details
- `POST /api/v1/patrols/{patrol_id}/gps` - Add GPS points to patrol

### Observations
- `POST /api/v1/observations/` - Create a new observation
- `POST /api/v1/observations/bulk` - Create multiple observations
- `GET /api/v1/observations/{observation_id}` - Get observation details
- `GET /api/v1/observations/patrol/{patrol_id}` - Get all observations for a patrol

### Photos
- `POST /api/v1/photos/upload` - Upload a photo
- `GET /api/v1/photos/{filename}` - Retrieve a photo
- `DELETE /api/v1/photos/{filename}` - Delete a photo

## Project Structure

```
backend/
├── app/
│   ├── api/                  # API endpoints
│   │   ├── patrols.py
│   │   ├── observations.py
│   │   └── photos.py
│   ├── models/               # Database models
│   │   ├── patrol.py
│   │   ├── gps_point.py
│   │   └── observation.py
│   ├── schemas/              # Pydantic schemas
│   │   ├── patrol.py
│   │   ├── gps_point.py
│   │   └── observation.py
│   ├── database.py           # Database configuration
│   └── main.py              # FastAPI application
├── uploads/                  # Uploaded photos storage
├── requirements.txt          # Python dependencies
└── README.md                # This file
```
