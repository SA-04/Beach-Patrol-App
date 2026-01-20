from pydantic import BaseModel, ConfigDict
from datetime import datetime
from typing import Optional, List, TYPE_CHECKING

if TYPE_CHECKING:
    from .gps_point import GpsPointResponse
    from .observation import ObservationResponse

class PatrolBase(BaseModel):
    start_time: datetime
    end_time: Optional[datetime] = None
    total_distance: Optional[float] = None
    weather: Optional[str] = None
    notes: Optional[str] = None

class PatrolCreate(PatrolBase):
    device_id: str

class PatrolResponse(PatrolBase):
    id: int
    device_id: str
    sync_status: str
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)

class PatrolWithDetails(PatrolResponse):
    gps_points: List['GpsPointResponse'] = []
    observations: List['ObservationResponse'] = []

    model_config = ConfigDict(from_attributes=True)
