from contextlib import asynccontextmanager

from fastapi import FastAPI
from pymongo import ASCENDING

from app.api.v1.router import api_router
from app.core.config import get_settings
from app.db.mongo import Mongo


async def ensure_indexes() -> None:
    db = Mongo.get_db()
    await db.users.create_index([("email", ASCENDING)], unique=True)
    await db.users.create_index([("username", ASCENDING)], unique=True)

    await db.friend_requests.create_index(
        [("from_user_id", ASCENDING), ("to_user_id", ASCENDING), ("status", ASCENDING)]
    )
    await db.friendships.create_index([("user_a", ASCENDING), ("user_b", ASCENDING)], unique=True)

    await db.shared_list_members.create_index(
        [("list_id", ASCENDING), ("user_id", ASCENDING)], unique=True
    )
    await db.shared_tasks.create_index([("list_id", ASCENDING), ("completed", ASCENDING)])
    await db.shared_task_activity.create_index([("list_id", ASCENDING), ("created_at", ASCENDING)])

    await db.buddy_streaks.create_index([("members", ASCENDING)])
    await db.streak_checkins.create_index(
        [("streak_id", ASCENDING), ("user_id", ASCENDING), ("checkin_date", ASCENDING)],
        unique=True,
    )


@asynccontextmanager
async def lifespan(_: FastAPI):
    Mongo.init()
    await ensure_indexes()
    yield
    Mongo.close()


settings = get_settings()
app = FastAPI(title=settings.app_name, lifespan=lifespan)
app.include_router(api_router, prefix=settings.api_prefix)


@app.get("/health")
async def health() -> dict:
    return {"status": "ok"}
