from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.api import patrols, observations, photos

app = FastAPI(
    title="Beach Patrol API",
    description="API for Beach Patrol mobile app data submission",
    version="1.0.0"
)

# Configure CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, specify actual origins
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include routers
app.include_router(patrols.router, prefix="/api/v1/patrols", tags=["patrols"])
app.include_router(observations.router, prefix="/api/v1/observations", tags=["observations"])
app.include_router(photos.router, prefix="/api/v1/photos", tags=["photos"])

@app.get("/")
async def root():
    return {
        "message": "Beach Patrol API",
        "version": "1.0.0",
        "status": "running"
    }

@app.get("/health")
async def health_check():
    return {"status": "healthy"}
