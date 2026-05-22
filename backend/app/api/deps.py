from typing import Annotated

from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer

from app.core.config import settings
from app.core.supabase_client import get_supabase_client

oauth2_scheme = OAuth2PasswordBearer(tokenUrl=f"{settings.API_V1_STR}/auth/login")


class CurrentUserBase:
    def __init__(self, uid: str, email: str, role: str, full_name: str = ""):
        self.uid = uid
        self.email = email
        self.role_name = role
        self.full_name = full_name or email


def get_current_user(token: Annotated[str, Depends(oauth2_scheme)]) -> CurrentUserBase:
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="No se pudo validar las credenciales",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        # BYPASS AUTHENTICATION
        # If the token contains our mock separator, we extract the email.
        # Otherwise default to admin.
        email = "admin@tecnoglass.com"
        if ":" in token:
            email = token.split(":")[0]
            
        return CurrentUserBase(
            uid="00000000-0000-0000-0000-000000000000",
            email=email,
            role="Admin",
            full_name=email.split("@")[0].capitalize()
        )
    except Exception:
        raise credentials_exception from None


def require_roles(*roles: str):
    normalized = {r.lower() for r in roles}

    def checker(user: Annotated[CurrentUserBase, Depends(get_current_user)]) -> CurrentUserBase:
        if user.role_name.lower() not in normalized:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Se requiere uno de estos roles: {', '.join(roles)}",
            )
        return user

    return checker


CurrentUser = Annotated[CurrentUserBase, Depends(get_current_user)]
AdminUser = Annotated[CurrentUserBase, Depends(require_roles("Admin"))]
SupervisorUser = Annotated[CurrentUserBase, Depends(require_roles("Admin", "Supervisor"))]
OperatorUser = Annotated[
    CurrentUserBase, Depends(require_roles("Admin", "Supervisor", "Operador"))
]
