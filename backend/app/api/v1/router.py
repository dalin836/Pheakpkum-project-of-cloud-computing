from fastapi import APIRouter

from app.api.v1.routes import account, auth, health, levels

api_router = APIRouter()
api_router.include_router(health.router, tags=["health"])
api_router.include_router(levels.router, prefix="/levels", tags=["levels"])
api_router.include_router(auth.router, prefix="/auth", tags=["auth"])
api_router.include_router(account.router, tags=["account"])
