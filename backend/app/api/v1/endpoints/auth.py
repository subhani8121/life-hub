from fastapi import APIRouter, Depends, HTTPException, status
from motor.motor_asyncio import AsyncIOMotorDatabase

from app.api.deps import get_current_user, get_db
from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    hash_password,
    now_utc,
    verify_password,
)
from app.schemas.auth import (
    AuthResponse,
    LoginRequest,
    RefreshRequest,
    RegisterRequest,
    UserOut,
)

router = APIRouter()


def _user_out(user: dict) -> UserOut:
    return UserOut(
        id=str(user["_id"]),
        email=user["email"],
        username=user["username"],
        display_name=user["display_name"],
        avatar_url=user.get("avatar_url"),
    )


@router.post("/register", response_model=AuthResponse, status_code=status.HTTP_201_CREATED)
async def register_user(
    payload: RegisterRequest,
    db: AsyncIOMotorDatabase = Depends(get_db),
) -> AuthResponse:
    email = payload.email.lower()
    username = payload.username.strip().lower()

    existing = await db.users.find_one({"$or": [{"email": email}, {"username": username}]})
    if existing:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Email or username already exists",
        )

    user_id = username
    user = {
        "_id": user_id,
        "email": email,
        "username": username,
        "display_name": payload.display_name.strip(),
        "avatar_url": None,
        "password_hash": hash_password(payload.password),
        "created_at": now_utc(),
    }
    await db.users.insert_one(user)

    return AuthResponse(
        access_token=create_access_token(user_id),
        refresh_token=create_refresh_token(user_id),
        user=_user_out(user),
    )


@router.post("/login", response_model=AuthResponse)
async def login_user(
    payload: LoginRequest,
    db: AsyncIOMotorDatabase = Depends(get_db),
) -> AuthResponse:
    identifier = payload.email_or_username.strip().lower()
    user = await db.users.find_one(
        {"$or": [{"email": identifier}, {"username": identifier}]}
    )
    if not user or not verify_password(payload.password, user["password_hash"]):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid credentials",
        )

    user_id = str(user["_id"])
    return AuthResponse(
        access_token=create_access_token(user_id),
        refresh_token=create_refresh_token(user_id),
        user=_user_out(user),
    )


@router.post("/refresh", response_model=AuthResponse)
async def refresh_tokens(
    payload: RefreshRequest,
    db: AsyncIOMotorDatabase = Depends(get_db),
) -> AuthResponse:
    try:
        token_payload = decode_token(payload.refresh_token)
    except ValueError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid refresh token",
        ) from None

    if token_payload.get("type") != "refresh":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid refresh token",
        )

    user_id = token_payload.get("sub")
    user = await db.users.find_one({"_id": user_id})
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User not found",
        )

    return AuthResponse(
        access_token=create_access_token(user_id),
        refresh_token=create_refresh_token(user_id),
        user=_user_out(user),
    )


@router.get("/me", response_model=UserOut)
async def current_user_profile(
    user: dict = Depends(get_current_user),
) -> UserOut:
    return _user_out(user)
