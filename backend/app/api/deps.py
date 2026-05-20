from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from motor.motor_asyncio import AsyncIOMotorDatabase
from pymongo import ReturnDocument

from app.core.security import decode_token
from app.db.mongo import Mongo

bearer_scheme = HTTPBearer(auto_error=True)


def get_db() -> AsyncIOMotorDatabase:
    return Mongo.get_db()


async def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
    db: AsyncIOMotorDatabase = Depends(get_db),
) -> dict:
    token = credentials.credentials
    try:
        payload = decode_token(token)
    except ValueError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token"
        ) from None

    if payload.get("type") != "access":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid access token"
        )

    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token payload"
        )

    user = await db.users.find_one({"_id": user_id})
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found"
        )
    return user


async def touch_activity(
    db: AsyncIOMotorDatabase,
    list_id: str,
    actor_id: str,
    action: str,
    task_id: str | None = None,
) -> dict:
    from app.core.security import now_utc

    activity = {
        "_id": f"{list_id}:{actor_id}:{action}:{now_utc().timestamp()}",
        "list_id": list_id,
        "actor_id": actor_id,
        "action": action,
        "task_id": task_id,
        "created_at": now_utc(),
    }
    await db.shared_task_activity.insert_one(activity)
    return activity


async def is_friends(db: AsyncIOMotorDatabase, user_a: str, user_b: str) -> bool:
    pair = sorted([user_a, user_b])
    friendship = await db.friendships.find_one({"user_a": pair[0], "user_b": pair[1]})
    return friendship is not None


async def ensure_list_member(
    db: AsyncIOMotorDatabase,
    list_id: str,
    user_id: str,
) -> dict:
    member = await db.shared_list_members.find_one({"list_id": list_id, "user_id": user_id})
    if not member:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You are not a member of this shared list",
        )
    return member


async def toggle_shared_task(
    db: AsyncIOMotorDatabase,
    task_id: str,
) -> dict | None:
    task = await db.shared_tasks.find_one({"_id": task_id})
    if not task:
        return None
    updated = await db.shared_tasks.find_one_and_update(
        {"_id": task_id},
        {"$set": {"completed": not task.get("completed", False)}},
        return_document=ReturnDocument.AFTER,
    )
    return updated
