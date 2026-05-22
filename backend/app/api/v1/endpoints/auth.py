import logging

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm

from app.api.deps import CurrentUser
from app.core.supabase_client import get_auth_client
from app.schemas.auth_schema import TokenResponse, UserResponse

router = APIRouter(prefix="/auth", tags=["Autenticación"])
logger = logging.getLogger(__name__)


@router.post("/login", response_model=TokenResponse)
async def login(form_data: OAuth2PasswordRequestForm = Depends()):
    """Login bypass — accept any email and password."""
    try:
        logger.info("Login bypass activado para: %s", form_data.username)
        # Generar un JWT falso realista por si el frontend lo decodifica. Agregamos el correo como prefijo
        mock_jwt = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJtb2NrLXVpZCIsIndyb2xlIjoiQWRtaW4iffQ.mocksignature"
        mock_token = f"{form_data.username.strip()}:{mock_jwt}"
        return TokenResponse(access_token=mock_token)
    except Exception as e:
        logger.error("Bypass login failed: %s", e)
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Error inesperado durante el bypass de login.",
        ) from e


@router.get("/me", response_model=UserResponse)
async def me(current_user: CurrentUser):
    # Supabase returns user metadata; we map what we have
    return UserResponse(
        id=0,  # Supabase user id is a UUID string; we keep placeholder integer
        username=current_user.email,
        full_name=current_user.full_name if hasattr(current_user, "full_name") else "",
        role=current_user.role_name,
        is_active=True,
    )
