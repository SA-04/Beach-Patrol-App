from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from app.database import get_db
from app.models import Observation, Patrol
from app.schemas import ObservationCreate, ObservationResponse

router = APIRouter()

@router.post("/", response_model=ObservationResponse, status_code=status.HTTP_201_CREATED)
async def create_observation(observation: ObservationCreate, db: Session = Depends(get_db)):
    """Create a new bird observation"""
    # Verify patrol exists
    patrol = db.query(Patrol).filter(Patrol.id == observation.patrol_id).first()
    if not patrol:
        raise HTTPException(status_code=404, detail="Patrol not found")

    db_observation = Observation(
        patrol_id=observation.patrol_id,
        species=observation.species,
        count=observation.count,
        condition=observation.condition,
        notes=observation.notes,
        latitude=observation.latitude,
        longitude=observation.longitude,
        timestamp=observation.timestamp,
        photo_path=observation.photo_path
    )
    db.add(db_observation)
    db.commit()
    db.refresh(db_observation)
    return db_observation

@router.post("/bulk", status_code=status.HTTP_201_CREATED)
async def create_observations_bulk(
    observations: List[ObservationCreate],
    db: Session = Depends(get_db)
):
    """Create multiple observations at once"""
    db_observations = []
    for obs in observations:
        # Verify patrol exists for each observation
        patrol = db.query(Patrol).filter(Patrol.id == obs.patrol_id).first()
        if not patrol:
            raise HTTPException(
                status_code=404,
                detail=f"Patrol {obs.patrol_id} not found"
            )

        db_observation = Observation(
            patrol_id=obs.patrol_id,
            species=obs.species,
            count=obs.count,
            condition=obs.condition,
            notes=obs.notes,
            latitude=obs.latitude,
            longitude=obs.longitude,
            timestamp=obs.timestamp,
            photo_path=obs.photo_path
        )
        db_observations.append(db_observation)

    db.add_all(db_observations)
    db.commit()

    return {
        "message": f"Created {len(db_observations)} observations",
        "count": len(db_observations)
    }

@router.get("/{observation_id}", response_model=ObservationResponse)
async def get_observation(observation_id: int, db: Session = Depends(get_db)):
    """Get a specific observation"""
    observation = db.query(Observation).filter(Observation.id == observation_id).first()
    if not observation:
        raise HTTPException(status_code=404, detail="Observation not found")
    return observation

@router.get("/patrol/{patrol_id}", response_model=List[ObservationResponse])
async def get_patrol_observations(patrol_id: int, db: Session = Depends(get_db)):
    """Get all observations for a specific patrol"""
    observations = db.query(Observation).filter(Observation.patrol_id == patrol_id).all()
    return observations
