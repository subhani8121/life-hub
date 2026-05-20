from datetime import timedelta

from fastapi import APIRouter, Depends, HTTPException, status
from motor.motor_asyncio import AsyncIOMotorDatabase

from app.api.deps import get_current_user, get_db, is_friends
from app.core.security import now_utc
from app.schemas.common import MessageResponse
from app.schemas.streaks import CreateStreakRequest, StreakCheckinOut, StreakOut

router = APIRouter()


@router.post("", response_model=StreakOut, status_code=status.HTTP_201_CREATED)
async def create_buddy_streak(
    payload: CreateStreakRequest,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> StreakOut:
    owner_id = str(current_user["_id"])
    unique_members = sorted(set([owner_id] + payload.member_ids))

    for member_id in unique_members:
        user = await db.users.find_one({"_id": member_id})
        if not user:
            raise HTTPException(status_code=404, detail=f"User {member_id} not found")
        if member_id != owner_id and not await is_friends(db, owner_id, member_id):
            raise HTTPException(
                status_code=403,
                detail=f"You can only add friends to streak ({member_id})",
            )

    streak_id = f"streak:{owner_id}:{int(now_utc().timestamp())}"
    doc = {
        "_id": streak_id,
        "name": payload.name.strip(),
        "owner_id": owner_id,
        "members": unique_members,
        "current_streak": 0,
        "best_streak": 0,
        "last_checkin_date": None,
        "created_at": now_utc(),
    }
    await db.buddy_streaks.insert_one(doc)

    return StreakOut(
        id=doc["_id"],
        name=doc["name"],
        owner_id=doc["owner_id"],
        members=doc["members"],
        current_streak=doc["current_streak"],
        best_streak=doc["best_streak"],
        last_checkin_date=doc["last_checkin_date"],
        created_at=doc["created_at"],
    )


@router.get("", response_model=list[StreakOut])
async def list_my_streaks(
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> list[StreakOut]:
    user_id = str(current_user["_id"])
    streaks = await db.buddy_streaks.find({"members": user_id}).to_list(length=200)
    return [
        StreakOut(
            id=doc["_id"],
            name=doc["name"],
            owner_id=doc["owner_id"],
            members=doc["members"],
            current_streak=doc["current_streak"],
            best_streak=doc["best_streak"],
            last_checkin_date=doc.get("last_checkin_date"),
            created_at=doc["created_at"],
        )
        for doc in streaks
    ]


@router.post("/{streak_id}/checkin", response_model=StreakCheckinOut)
async def checkin_streak(
    streak_id: str,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> StreakCheckinOut:
    user_id = str(current_user["_id"])
    streak = await db.buddy_streaks.find_one({"_id": streak_id})
    if not streak:
        raise HTTPException(status_code=404, detail="Streak not found")
    if user_id not in streak["members"]:
        raise HTTPException(status_code=403, detail="Not a streak member")

    today = now_utc().date()
    checkin_id = f"{streak_id}:{user_id}:{today.isoformat()}"
    existing = await db.streak_checkins.find_one({"_id": checkin_id})
    if existing:
        return StreakCheckinOut(
            id=existing["_id"],
            streak_id=existing["streak_id"],
            user_id=existing["user_id"],
            checkin_date=existing["checkin_date"],
            created_at=existing["created_at"],
        )

    checkin_doc = {
        "_id": checkin_id,
        "streak_id": streak_id,
        "user_id": user_id,
        "checkin_date": today,
        "created_at": now_utc(),
    }
    await db.streak_checkins.insert_one(checkin_doc)

    last_date = streak.get("last_checkin_date")
    if last_date is None:
        current_streak = 1
    elif today == (last_date + timedelta(days=1)):
        current_streak = streak["current_streak"] + 1
    elif today == last_date:
        current_streak = streak["current_streak"]
    else:
        current_streak = 1

    best_streak = max(streak.get("best_streak", 0), current_streak)
    await db.buddy_streaks.update_one(
        {"_id": streak_id},
        {
            "$set": {
                "current_streak": current_streak,
                "best_streak": best_streak,
                "last_checkin_date": today,
            }
        },
    )

    return StreakCheckinOut(
        id=checkin_doc["_id"],
        streak_id=checkin_doc["streak_id"],
        user_id=checkin_doc["user_id"],
        checkin_date=checkin_doc["checkin_date"],
        created_at=checkin_doc["created_at"],
    )


@router.delete("/{streak_id}", response_model=MessageResponse)
async def delete_streak(
    streak_id: str,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> MessageResponse:
    streak = await db.buddy_streaks.find_one({"_id": streak_id})
    if not streak:
        raise HTTPException(status_code=404, detail="Streak not found")

    if streak["owner_id"] != str(current_user["_id"]):
        raise HTTPException(status_code=403, detail="Only owner can delete streak")

    await db.buddy_streaks.delete_one({"_id": streak_id})
    await db.streak_checkins.delete_many({"streak_id": streak_id})
    return MessageResponse(message="Streak deleted")
