import os

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from starlette.middleware.body_limit import RequestBodyLimitMiddleware
from strawberry.fastapi import GraphQLRouter

from app.graphql.schema import schema
from app.version import PYPROJECT_PATH, read_project_version

MAX_BODY_BYTES = 65_536

app = FastAPI(
    title="baozi-food API",
    version=read_project_version(PYPROJECT_PATH),
)
app.add_middleware(RequestBodyLimitMiddleware, max_body_size=MAX_BODY_BYTES)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[os.environ.get("FRONTEND_ORIGIN") or "http://localhost:3000"],
    allow_methods=["GET", "POST"],
    allow_headers=["content-type"],
)
app.include_router(GraphQLRouter(schema), prefix="/graphql")
