import asyncio
import threading
from typing import Any

import httpx2
import pytest

from app.main import app
from app.services import app_info

APP_INFO_QUERY = "{ appInfo { dbSchemaVersion } }"
HEALTH_QUERY = "{ health }"


def test_a_slow_database_call_does_not_hold_up_other_requests(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    started = threading.Event()
    release = threading.Event()

    def slow_schema_version() -> str:
        started.set()
        return "1" if release.wait(timeout=2) else "blocked the event loop"

    monkeypatch.setattr(app_info, "get_schema_version", slow_schema_version)

    async def scenario() -> tuple[Any, Any]:
        transport = httpx2.ASGITransport(app=app)
        async with httpx2.AsyncClient(transport=transport, base_url="http://test") as client:
            slow = asyncio.create_task(client.post("/graphql", json={"query": APP_INFO_QUERY}))
            assert await asyncio.to_thread(started.wait, 2)
            health = await client.post("/graphql", json={"query": HEALTH_QUERY})
            release.set()
            return health.json(), (await slow).json()

    health, slow = asyncio.run(scenario())

    assert health == {"data": {"health": "ok"}}
    assert slow == {"data": {"appInfo": {"dbSchemaVersion": "1"}}}
