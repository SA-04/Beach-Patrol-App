from sqlalchemy import Column, Integer, String, Float, DateTime
from sqlalchemy.orm import relationship
from app.database import Base
from datetime import datetime

class Patrol(Base):
    __tablename__ = "patrols"

    id = Column(Integer, primary_key=True, index=True)
    device_id = Column(String, index=True)  # To track which device submitted
    start_time = Column(DateTime, nullable=False)
    end_time = Column(DateTime, nullable=True)
    total_distance = Column(Float, nullable=True)
    weather = Column(String, nullable=True)
    notes = Column(String, nullable=True)
    sync_status = Column(String, default="synced")
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    # Relationships
    gps_points = relationship("GpsPoint", back_populates="patrol", cascade="all, delete-orphan")
    observations = relationship("Observation", back_populates="patrol", cascade="all, delete-orphan")
