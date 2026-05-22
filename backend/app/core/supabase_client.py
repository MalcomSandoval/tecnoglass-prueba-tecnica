from functools import lru_cache
import os

# pyrefly: ignore [missing-import]
from supabase import Client, create_client

from app.core.config import settings


@lru_cache
def get_supabase_client() -> Client:
    """Return the initialized Supabase client with SERVICE_ROLE_KEY.
    Raises RuntimeError if not configured.
    """
    if not settings.SUPABASE_URL or not settings.SUPABASE_SERVICE_ROLE_KEY:
        raise RuntimeError(
            "Supabase no configurado. Defina SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY en .env"
        )
    return create_client(settings.SUPABASE_URL, settings.SUPABASE_SERVICE_ROLE_KEY)

def get_auth_client():
    return get_supabase_client().auth