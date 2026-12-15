from fastapi import APIRouter, Header, HTTPException
from pydantic import BaseModel

router = APIRouter()


class LoginRequest(BaseModel):
    username: str
    password: str


class RegisterRequest(BaseModel):
    username: str
    email: str
    password: str
    full_name: str | None = None


class RefreshRequest(BaseModel):
    refresh_token: str


class AuthUser(BaseModel):
    id: int
    username: str
    email: str
    full_name: str | None = None
    level: int = 1
    xp: int = 0
    games_played: int = 0
    games_won: int = 0
    total_score: int = 0


USERS: dict[str, dict] = {}
TOKENS: dict[str, str] = {}


def _public_user(username: str) -> AuthUser:
    user = USERS[username]
    return AuthUser(id=user["id"], **{
        key: value
        for key, value in user.items()
        if key in {"username", "email", "full_name", "level", "xp", "games_played", "games_won", "total_score"}
    })


def _auth_response(username: str) -> dict:
    token = f"token-{username}"
    refresh = f"refresh-{username}"
    TOKENS[token] = username
    return {
        "access_token": token,
        "refresh_token": refresh,
        "user": _public_user(username).model_dump(),
    }


def _require_user(authorization: str | None) -> dict:
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Authentication required")
    token = authorization.removeprefix("Bearer ").strip()
    username = TOKENS.get(token)
    if username is None:
        raise HTTPException(status_code=401, detail="Invalid or expired token")
    return USERS[username]


@router.post("/login")
def login(payload: LoginRequest) -> dict:
    user = USERS.get(payload.username)
    if user is None or user["password"] != payload.password:
        raise HTTPException(status_code=401, detail="Invalid username or password")
    return _auth_response(payload.username)


@router.post("/register", status_code=201)
def register(payload: RegisterRequest) -> dict:
    if payload.username in USERS:
        raise HTTPException(status_code=400, detail="Username is already registered")
    if payload.password.strip() == "":
        raise HTTPException(status_code=400, detail="Password is required")

    USERS[payload.username] = {
        "id": len(USERS) + 1,
        "username": payload.username,
        "email": payload.email,
        "password": payload.password,
        "full_name": payload.full_name,
        "level": 1,
        "xp": 0,
        "games_played": 0,
        "games_won": 0,
        "total_score": 0,
    }
    return _auth_response(payload.username)


@router.post("/refresh")
def refresh(payload: RefreshRequest) -> dict:
    if not payload.refresh_token.startswith("refresh-"):
        raise HTTPException(status_code=401, detail="Invalid refresh token")
    username = payload.refresh_token.removeprefix("refresh-")
    if username not in USERS:
        raise HTTPException(status_code=401, detail="Invalid refresh token")
    return _auth_response(username)


@router.post("/logout")
def logout(authorization: str | None = Header(default=None)) -> dict:
    if authorization and authorization.startswith("Bearer "):
        TOKENS.pop(authorization.removeprefix("Bearer ").strip(), None)
    return {"status": "logged_out"}
