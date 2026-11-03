from app.repositories import app_meta

SCHEMA_VERSION_KEY = "schema_version"


def get_schema_version() -> str:
    value = app_meta.get_value(SCHEMA_VERSION_KEY)
    if value is None:
        raise LookupError(SCHEMA_VERSION_KEY)
    return value
