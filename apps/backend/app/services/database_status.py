import asyncio
import logging
from dataclasses import dataclass
from datetime import UTC, datetime
from typing import Any
from weakref import WeakKeyDictionary

from app.repositories import database

DEADLINE_SECONDS = 8
MAX_CHECKS = 4
logger = logging.getLogger(__name__)
slots: WeakKeyDictionary[asyncio.AbstractEventLoop, asyncio.Semaphore] = WeakKeyDictionary()


@dataclass
class CheckFailures:
    since: datetime
    count: int = 0


failures = CheckFailures(since=datetime.now(UTC))


async def stop(check: asyncio.Task[None], opened: list[Any]) -> None:
    if check.done():
        return
    if not opened or opened[0].closed or not database.disconnect(opened[0]):
        check.cancel()
    await asyncio.wait({check})


async def run_check(seconds: float) -> None:
    opened: list[Any] = []
    check = asyncio.create_task(database.ping(opened))
    try:
        done, _ = await asyncio.wait({check}, timeout=seconds)
        if not done:
            raise TimeoutError
        check.result()
    finally:
        await stop(check, opened)
        if not check.cancelled():
            check.exception()


async def is_reachable() -> bool:
    loop = asyncio.get_running_loop()
    slot = slots.setdefault(loop, asyncio.Semaphore(MAX_CHECKS))
    deadline = loop.time() + DEADLINE_SECONDS
    try:
        await asyncio.wait_for(slot.acquire(), DEADLINE_SECONDS)
        try:
            await run_check(deadline - loop.time())
        finally:
            slot.release()
    except Exception as error:
        failures.count += 1
        logger.warning("database.unreachable error_class=%s", type(error).__name__)
        return False
    return True
