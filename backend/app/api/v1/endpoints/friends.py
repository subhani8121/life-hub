from fastapi import APIRouter, Depends, HTTPException, status
from motor.motor_asyncio import AsyncIOMotorDatabase

from app.api.deps import get_current_user, get_db
from app.core.security import now_utc
from app.schemas.friends import (
    FriendOut,
    FriendRequestOut,
    FriendRequestRespondRequest,
    SendFriendRequestRequest,
)

router = APIRouter()


def _request_out(doc: dict, from_user: dict, to_user: dict) -> FriendRequestOut:
    return FriendRequestOut(
        id=str(doc["_id"]),
        from_user_id=doc["from_user_id"],
        from_username=from_user["username"],
        to_user_id=doc["to_user_id"],
        to_username=to_user["username"],
        status=doc["status"],
        created_at=doc["created_at"],
    )


@router.post("/requests", response_model=FriendRequestOut, status_code=status.HTTP_201_CREATED)
async def send_friend_request(
    payload: SendFriendRequestRequest,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> FriendRequestOut:
    target = await db.users.find_one({"username": payload.username.lower().strip()})
    if not target:
        raise HTTPException(status_code=404, detail="Target user not found")

    from_user_id = str(current_user["_id"])
    to_user_id = str(target["_id"])
    if from_user_id == to_user_id:
        raise HTTPException(status_code=400, detail="Cannot send request to yourself")

    pair = sorted([from_user_id, to_user_id])
    existing_friendship = await db.friendships.find_one(
        {"user_a": pair[0], "user_b": pair[1]}
    )
    if existing_friendship:
        raise HTTPException(status_code=409, detail="Already friends")

    existing_request = await db.friend_requests.find_one(
        {
            "$or": [
                {"from_user_id": from_user_id, "to_user_id": to_user_id, "status": "pending"},
                {"from_user_id": to_user_id, "to_user_id": from_user_id, "status": "pending"},
            ]
        }
    )
    if existing_request:
        raise HTTPException(status_code=409, detail="Pending request already exists")

    request_id = f"{from_user_id}:{to_user_id}:{int(now_utc().timestamp())}"
    request_doc = {
        "_id": request_id,
        "from_user_id": from_user_id,
        "to_user_id": to_user_id,
        "status": "pending",
        "created_at": now_utc(),
        "responded_at": None,
    }
    await db.friend_requests.insert_one(request_doc)
    return _request_out(request_doc, current_user, target)


@router.get("/requests/incoming", response_model=list[FriendRequestOut])
async def list_incoming_requests(
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> list[FriendRequestOut]:
    current_user_id = str(current_user["_id"])
    requests = await db.friend_requests.find(
        {"to_user_id": current_user_id, "status": "pending"}
    ).to_list(length=200)

    results: list[FriendRequestOut] = []
    for req in requests:
        from_user = await db.users.find_one({"_id": req["from_user_id"]})
        if not from_user:
            continue
        results.append(_request_out(req, from_user, current_user))
    return results


@router.get("/requests/outgoing", response_model=list[FriendRequestOut])
async def list_outgoing_requests(
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> list[FriendRequestOut]:
    current_user_id = str(current_user["_id"])
    requests = await db.friend_requests.find(
        {"from_user_id": current_user_id, "status": "pending"}
    ).to_list(length=200)

    results: list[FriendRequestOut] = []
    for req in requests:
        to_user = await db.users.find_one({"_id": req["to_user_id"]})
        if not to_user:
            continue
        results.append(_request_out(req, current_user, to_user))
    return results


@router.post("/requests/{request_id}/respond", response_model=FriendRequestOut)
async def respond_friend_request(
    request_id: str,
    payload: FriendRequestRespondRequest,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> FriendRequestOut:
    request_doc = await db.friend_requests.find_one({"_id": request_id})
    if not request_doc or request_doc.get("status") != "pending":
        raise HTTPException(status_code=404, detail="Pending request not found")

    current_user_id = str(current_user["_id"])
    if request_doc["to_user_id"] != current_user_id:
        raise HTTPException(status_code=403, detail="Not allowed to respond to this request")

    new_status = "accepted" if payload.accept else "rejected"
    await db.friend_requests.update_one(
        {"_id": request_id},
        {"$set": {"status": new_status, "responded_at": now_utc()}},
    )
    request_doc["status"] = new_status

    from_user = await db.users.find_one({"_id": request_doc["from_user_id"]})
    if not from_user:
        raise HTTPException(status_code=404, detail="Request sender no longer exists")

    if payload.accept:
        pair = sorted([request_doc["from_user_id"], request_doc["to_user_id"]])
        friendship_id = f"{pair[0]}:{pair[1]}"
        await db.friendships.update_one(
            {"_id": friendship_id},
            {
                "$setOnInsert": {
                    "_id": friendship_id,
                    "user_a": pair[0],
                    "user_b": pair[1],
                    "created_at": now_utc(),
                }
            },
            upsert=True,
        )

    return _request_out(request_doc, from_user, current_user)


@router.get("", response_model=list[FriendOut])
async def list_friends(
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> list[FriendOut]:
    current_user_id = str(current_user["_id"])
    friendships = await db.friendships.find(
        {"$or": [{"user_a": current_user_id}, {"user_b": current_user_id}]}
    ).to_list(length=500)

    friend_ids: set[str] = set()
    for friendship in friendships:
        friend_ids.add(
            friendship["user_b"]
            if friendship["user_a"] == current_user_id
            else friendship["user_a"]
        )

    if not friend_ids:
        return []

    users = await db.users.find({"_id": {"$in": list(friend_ids)}}).to_list(length=500)
    return [
        FriendOut(
            user_id=str(user["_id"]),
            username=user["username"],
            display_name=user["display_name"],
        )
        for user in users
    ]
