from datetime import datetime

from pydantic import BaseModel, Field


class CreateSharedListRequest(BaseModel):
    name: str = Field(min_length=2, max_length=60)


class InviteSharedListMemberRequest(BaseModel):
    user_id: str


class SharedListOut(BaseModel):
    id: str
    name: str
    owner_id: str
    created_at: datetime
    member_count: int = 1


class CreateSharedTaskRequest(BaseModel):
    title: str = Field(min_length=2, max_length=120)
    assigned_to: str | None = None
    due_at: datetime | None = None


class SharedTaskOut(BaseModel):
    id: str
    list_id: str
    title: str
    assigned_to: str | None = None
    completed: bool
    due_at: datetime | None = None
    created_by: str
    created_at: datetime
    updated_at: datetime


class SharedTaskActivityOut(BaseModel):
    id: str
    list_id: str
    actor_id: str
    action: str
    task_id: str | None = None
    created_at: datetime
