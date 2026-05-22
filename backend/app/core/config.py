from pydantic_settings import BaseSettings


class Configs(BaseSettings):
    API_V1_STR: str = "/api/v1"
    PROJECT_NAME: str = "GlassFlow MES"

    SECRET_KEY: str = "glassflow_super_secret_key_para_desarrollo"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 480

    # Supabase (base de datos + autenticación)
    SUPABASE_URL: str = ""
    SUPABASE_SERVICE_ROLE_KEY: str = ""

    model_config = {
        "env_file": (".env", "../.env"),
        "case_sensitive": True,
        "extra": "ignore",
    }


settings = Configs()
