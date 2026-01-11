from pydantic import BaseModel, ConfigDict
from datetime import datetime
from typing import Optional

class GpsPointBase(BaseModel):
    latitude: float
    longitude: float
    accuracy: Optional[float] = None
    altitude: Optional[float] = None
    speed: Optional[float] = None
    timestamp: datetime

class GpsPointCreate(GpsPointBase):
    patrol_id: int

class GpsPointResponse(GpsPointBase):
    id: int
    patrol_id: int

    model_config = ConfigDict(from_attributes=True)
