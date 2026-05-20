from fastapi import APIRouter, Depends, HTTPException, status
from motor.motor_asyncio import AsyncIOMotorDatabase

from app.api.deps import (
    ensure_list_member,
    get_current_user,
    get_db,
    is_friends,
    touch_activity,
    toggle_shared_task,
)
from app.core.security import now_utc
from app.schemas.common import MessageResponse
from app.schemas.shared import (
    CreateSharedListRequest,
    CreateSharedTaskRequest,
    InviteSharedListMemberRequest,
    SharedListOut,
    SharedTaskActivityOut,
    SharedTaskOut,
)

router = APIRouter()


@router.post("/lists", response_model=SharedListOut, status_code=status.HTTP_201_CREATED)
async def create_shared_list(
    payload: CreateSharedListRequest,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> SharedListOut:
    owner_id = str(current_user["_id"])
    list_id = f"list:{owner_id}:{int(now_utc().timestamp())}"
    doc = {
        "_id": list_id,
        "name": payload.name.strip(),
        "owner_id": owner_id,
        "created_at": now_utc(),
    }
    await db.shared_lists.insert_one(doc)
    await db.shared_list_members.insert_one(
        {
            "_id": f"{list_id}:{owner_id}",
            "list_id": list_id,
            "user_id": owner_id,
            "role": "owner",
            "joined_at": now_utc(),
        }
    )
    return SharedListOut(
        id=list_id,
        name=doc["name"],
        owner_id=owner_id,
        created_at=doc["created_at"],
        member_count=1,
    )


@router.get("/lists", response_model=list[SharedListOut])
async def list_my_shared_lists(
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> list[SharedListOut]:
    user_id = str(current_user["_id"])
    memberships = await db.shared_list_members.find({"user_id": user_id}).to_list(length=200)
    if not memberships:
        return []

    list_ids = [membership["list_id"] for membership in memberships]
    lists = await db.shared_lists.find({"_id": {"$in": list_ids}}).to_list(length=200)

    member_counts = {}
    for list_id in list_ids:
        member_counts[list_id] = await db.shared_list_members.count_documents(
            {"list_id": list_id}
        )

    return [
        SharedListOut(
            id=doc["_id"],
            name=doc["name"],
            owner_id=doc["owner_id"],
            created_at=doc["created_at"],
            member_count=member_counts.get(doc["_id"], 1),
        )
        for doc in lists
    ]


@router.post("/lists/{list_id}/invite", response_model=MessageResponse)
async def invite_member_to_list(
    list_id: str,
    payload: InviteSharedListMemberRequest,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> MessageResponse:
    user_id = str(current_user["_id"])
    member = await ensure_list_member(db, list_id, user_id)
    if member.get("role") != "owner":
        raise HTTPException(status_code=403, detail="Only owner can invite members")

    target_user = await db.users.find_one({"_id": payload.user_id})
    if not target_user:
        raise HTTPException(status_code=404, detail="User not found")

    if not await is_friends(db, user_id, payload.user_id):
        raise HTTPException(status_code=403, detail="You can only invite friends")

    await db.shared_list_members.update_one(
        {"_id": f"{list_id}:{payload.user_id}"},
        {
            "$setOnInsert": {
                "_id": f"{list_id}:{payload.user_id}",
                "list_id": list_id,
                "user_id": payload.user_id,
                "role": "member",
                "joined_at": now_utc(),
            }
        },
        upsert=True,
    )
    return MessageResponse(message="Member invited")


@router.get("/lists/{list_id}/tasks", response_model=list[SharedTaskOut])
async def list_shared_tasks(
    list_id: str,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> list[SharedTaskOut]:
    await ensure_list_member(db, list_id, str(current_user["_id"]))
    tasks = await db.shared_tasks.find({"list_id": list_id}).to_list(length=500)
    return [
        SharedTaskOut(
            id=task["_id"],
            list_id=task["list_id"],
            title=task["title"],
            assigned_to=task.get("assigned_to"),
            completed=task.get("completed", False),
            due_at=task.get("due_at"),
            created_by=task["created_by"],
            created_at=task["created_at"],
            updated_at=task["updated_at"],
        )
        for task in tasks
    ]


@router.post("/lists/{list_id}/tasks", response_model=SharedTaskOut, status_code=status.HTTP_201_CREATED)
async def create_shared_task(
    list_id: str,
    payload: CreateSharedTaskRequest,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> SharedTaskOut:
    actor_id = str(current_user["_id"])
    await ensure_list_member(db, list_id, actor_id)

    if payload.assigned_to:
        await ensure_list_member(db, list_id, payload.assigned_to)

    task_id = f"task:{list_id}:{int(now_utc().timestamp() * 1000)}"
    doc = {
        "_id": task_id,
        "list_id": list_id,
        "title": payload.title.strip(),
        "assigned_to": payload.assigned_to,
        "completed": False,
        "due_at": payload.due_at,
        "created_by": actor_id,
        "created_at": now_utc(),
        "updated_at": now_utc(),
    }
    await db.shared_tasks.insert_one(doc)
    await touch_activity(db, list_id, actor_id, "task_created", task_id=task_id)

    return SharedTaskOut(
        id=doc["_id"],
        list_id=doc["list_id"],
        title=doc["title"],
        assigned_to=doc.get("assigned_to"),
        completed=doc["completed"],
        due_at=doc.get("due_at"),
        created_by=doc["created_by"],
        created_at=doc["created_at"],
        updated_at=doc["updated_at"],
    )


@router.patch("/tasks/{task_id}/toggle", response_model=SharedTaskOut)
async def toggle_task_status(
    task_id: str,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> SharedTaskOut:
    actor_id = str(current_user["_id"])
    task = await db.shared_tasks.find_one({"_id": task_id})
    if not task:
        raise HTTPException(status_code=404, detail="Task not found")
    await ensure_list_member(db, task["list_id"], actor_id)

    updated_task = await toggle_shared_task(db, task_id)
    if not updated_task:
        raise HTTPException(status_code=404, detail="Task not found")
    await db.shared_tasks.update_one(
        {"_id": task_id},
        {"$set": {"updated_at": now_utc()}},
    )
    await touch_activity(db, task["list_id"], actor_id, "task_toggled", task_id=task_id)

    return SharedTaskOut(
        id=updated_task["_id"],
        list_id=updated_task["list_id"],
        title=updated_task["title"],
        assigned_to=updated_task.get("assigned_to"),
        completed=updated_task.get("completed", False),
        due_at=updated_task.get("due_at"),
        created_by=updated_task["created_by"],
        created_at=updated_task["created_at"],
        updated_at=now_utc(),
    )


@router.delete("/tasks/{task_id}", response_model=MessageResponse)
async def delete_shared_task(
    task_id: str,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> MessageResponse:
    actor_id = str(current_user["_id"])
    task = await db.shared_tasks.find_one({"_id": task_id})
    if not task:
        raise HTTPException(status_code=404, detail="Task not found")
    await ensure_list_member(db, task["list_id"], actor_id)

    await db.shared_tasks.delete_one({"_id": task_id})
    await touch_activity(db, task["list_id"], actor_id, "task_deleted", task_id=task_id)
    return MessageResponse(message="Task deleted")


@router.get("/lists/{list_id}/activity", response_model=list[SharedTaskActivityOut])
async def list_shared_activity(
    list_id: str,
    db: AsyncIOMotorDatabase = Depends(get_db),
    current_user: dict = Depends(get_current_user),
) -> list[SharedTaskActivityOut]:
    await ensure_list_member(db, list_id, str(current_user["_id"]))
    docs = await db.shared_task_activity.find({"list_id": list_id}).to_list(length=200)
    return [
        SharedTaskActivityOut(
            id=str(doc["_id"]),
            list_id=doc["list_id"],
            actor_id=doc["actor_id"],
            action=doc["action"],
            task_id=doc.get("task_id"),
            created_at=doc["created_at"],
        )
        for doc in docs
    ]
