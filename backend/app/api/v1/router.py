from fastapi import APIRouter

from .endpoints import auth, friends, shared, streaks

api_router = APIRouter()
api_router.include_router(auth.router, prefix="/auth", tags=["auth"])
api_router.include_router(friends.router, prefix="/friends", tags=["friends"])
api_router.include_router(shared.router, prefix="/shared", tags=["shared"])
api_router.include_router(streaks.router, prefix="/streaks", tags=["streaks"])
