from .gps_point import GpsPointCreate, GpsPointResponse
from .observation import ObservationCreate, ObservationResponse
from .patrol import PatrolCreate, PatrolResponse, PatrolWithDetails

# Resolve forward references for Pydantic models
PatrolWithDetails.model_rebuild()

__all__ = [
    "PatrolCreate", "PatrolResponse", "PatrolWithDetails",
    "GpsPointCreate", "GpsPointResponse",
    "ObservationCreate", "ObservationResponse"
]
