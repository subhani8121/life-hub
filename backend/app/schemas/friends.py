from datetime import datetime

from pydantic import BaseModel


class SendFriendRequestRequest(BaseModel):
    username: str


class FriendRequestRespondRequest(BaseModel):
    accept: bool


class FriendRequestOut(BaseModel):
    id: str
    from_user_id: str
    from_username: str
    to_user_id: str
    to_username: str
    status: str
    created_at: datetime


class FriendOut(BaseModel):
    user_id: str
    username: str
    display_name: str
