import tomllib
from pathlib import Path

PYPROJECT_PATH = Path(__file__).resolve().parent.parent / "pyproject.toml"


def read_project_version(pyproject: Path) -> str:
    with pyproject.open("rb") as file:
        data = tomllib.load(file)
    version = data.get("project", {}).get("version")
    if not isinstance(version, str):
        raise LookupError("project.version")
    return version
