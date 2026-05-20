from datetime import date, datetime

from pydantic import BaseModel, Field


class CreateStreakRequest(BaseModel):
    name: str = Field(min_length=2, max_length=60)
    member_ids: list[str] = Field(default_factory=list)


class StreakOut(BaseModel):
    id: str
    name: str
    owner_id: str
    members: list[str]
    current_streak: int
    best_streak: int
    last_checkin_date: date | None = None
    created_at: datetime


class StreakCheckinOut(BaseModel):
    id: str
    streak_id: str
    user_id: str
    checkin_date: date
    created_at: datetime
