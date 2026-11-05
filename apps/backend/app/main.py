import os

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from strawberry.fastapi import GraphQLRouter

from app.graphql.schema import schema

app = FastAPI(title="AI Food Recommendation API")
app.add_middleware(
    CORSMiddleware,
    allow_origins=[os.environ.get("FRONTEND_ORIGIN") or "http://localhost:3000"],
    allow_methods=["GET", "POST"],
    allow_headers=["content-type"],
)
app.include_router(GraphQLRouter(schema), prefix="/graphql")
