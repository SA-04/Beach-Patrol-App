from sqlalchemy import Column, Integer, String, Float, DateTime, ForeignKey
from sqlalchemy.orm import relationship
from app.database import Base

class Observation(Base):
    __tablename__ = "observations"

    id = Column(Integer, primary_key=True, index=True)
    patrol_id = Column(Integer, ForeignKey("patrols.id"), nullable=False)
    species = Column(String, nullable=False)
    count = Column(Integer, nullable=False, default=1)
    condition = Column(String, nullable=True)
    notes = Column(String, nullable=True)
    latitude = Column(Float, nullable=False)
    longitude = Column(Float, nullable=False)
    timestamp = Column(DateTime, nullable=False)
    photo_path = Column(String, nullable=True)  # Server-side path to uploaded photo

    # Relationships
    patrol = relationship("Patrol", back_populates="observations")
