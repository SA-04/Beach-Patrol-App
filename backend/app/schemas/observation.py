from pydantic import BaseModel, ConfigDict
from datetime import datetime
from typing import Optional

class ObservationBase(BaseModel):
    species: str
    count: int = 1
    condition: Optional[str] = None
    notes: Optional[str] = None
    latitude: float
    longitude: float
    timestamp: datetime

class ObservationCreate(ObservationBase):
    patrol_id: int
    photo_path: Optional[str] = None

class ObservationResponse(ObservationBase):
    id: int
    patrol_id: int
    photo_path: Optional[str] = None

    model_config = ConfigDict(from_attributes=True)
