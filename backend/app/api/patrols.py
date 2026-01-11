from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from app.database import get_db
from app.models import Patrol, GpsPoint
from app.schemas import PatrolCreate, PatrolResponse, PatrolWithDetails, GpsPointCreate

router = APIRouter()

@router.post("/", response_model=PatrolResponse, status_code=status.HTTP_201_CREATED)
async def create_patrol(patrol: PatrolCreate, db: Session = Depends(get_db)):
    """Create a new patrol record"""
    db_patrol = Patrol(
        device_id=patrol.device_id,
        start_time=patrol.start_time,
        end_time=patrol.end_time,
        total_distance=patrol.total_distance,
        weather=patrol.weather,
        notes=patrol.notes,
        sync_status="synced"
    )
    db.add(db_patrol)
    db.commit()
    db.refresh(db_patrol)
    return db_patrol

@router.post("/{patrol_id}/gps", status_code=status.HTTP_201_CREATED)
async def add_gps_points(
    patrol_id: int,
    gps_points: List[GpsPointCreate],
    db: Session = Depends(get_db)
):
    """Add GPS points to a patrol"""
    # Verify patrol exists
    patrol = db.query(Patrol).filter(Patrol.id == patrol_id).first()
    if not patrol:
        raise HTTPException(status_code=404, detail="Patrol not found")

    # Create GPS points
    db_gps_points = []
    for gps_point in gps_points:
        db_gps_point = GpsPoint(
            patrol_id=patrol_id,
            latitude=gps_point.latitude,
            longitude=gps_point.longitude,
            accuracy=gps_point.accuracy,
            altitude=gps_point.altitude,
            speed=gps_point.speed,
            timestamp=gps_point.timestamp
        )
        db_gps_points.append(db_gps_point)

    db.add_all(db_gps_points)
    db.commit()

    return {"message": f"Added {len(db_gps_points)} GPS points", "count": len(db_gps_points)}

@router.get("/{patrol_id}", response_model=PatrolWithDetails)
async def get_patrol(patrol_id: int, db: Session = Depends(get_db)):
    """Get a specific patrol with all details"""
    patrol = db.query(Patrol).filter(Patrol.id == patrol_id).first()
    if not patrol:
        raise HTTPException(status_code=404, detail="Patrol not found")
    return patrol

@router.get("/", response_model=List[PatrolResponse])
async def list_patrols(skip: int = 0, limit: int = 100, db: Session = Depends(get_db)):
    """List all patrols"""
    patrols = db.query(Patrol).offset(skip).limit(limit).all()
    return patrols

@router.delete("/{patrol_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_patrol(patrol_id: int, db: Session = Depends(get_db)):
    """Delete a patrol and all associated data (GPS points, observations, photos)"""
    from app.models import Observation
    import os
    from pathlib import Path

    # Get patrol
    patrol = db.query(Patrol).filter(Patrol.id == patrol_id).first()
    if not patrol:
        raise HTTPException(status_code=404, detail="Patrol not found")

    # Delete associated photos from filesystem
    observations = db.query(Observation).filter(Observation.patrol_id == patrol_id).all()
    for obs in observations:
        if obs.photo_path:
            photo_file = Path("uploads/photos") / obs.photo_path
            if photo_file.exists():
                try:
                    os.remove(photo_file)
                    print(f"Deleted photo: {photo_file}")
                except Exception as e:
                    print(f"Failed to delete photo {photo_file}: {e}")

    # Delete patrol (cascades to GPS points and observations due to relationship setup)
    db.delete(patrol)
    db.commit()

    return None
