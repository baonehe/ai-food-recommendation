import http.client
import json
import time
import urllib.parse
import urllib.request
from collections.abc import Callable
from typing import Protocol

from app.catalog import in_city

Coordinates = tuple[float, float]
Fetch = Callable[[urllib.request.Request, float], bytes]

SEARCH_URL = "https://nominatim.openstreetmap.org/search"
DEFAULT_USER_AGENT = "baozi-food-importer/0.1"
CITY = "Thành phố Hồ Chí Minh, Việt Nam"


class Geocoder(Protocol):
    def __call__(self, address: str, district: str) -> Coordinates | None: ...


def fetch_url(request: urllib.request.Request, timeout: float) -> bytes:
    with urllib.request.urlopen(request, timeout=timeout) as response:
        body: bytes = response.read()
        return body


class NominatimGeocoder:
    def __init__(
        self,
        user_agent: str = DEFAULT_USER_AGENT,
        *,
        min_interval: float = 1.0,
        timeout: float = 10.0,
        fetch: Fetch = fetch_url,
        clock: Callable[[], float] = time.monotonic,
        sleep: Callable[[float], None] = time.sleep,
    ) -> None:
        self._user_agent = user_agent
        self._min_interval = min_interval
        self._timeout = timeout
        self._fetch = fetch
        self._clock = clock
        self._sleep = sleep
        self._last_request: float | None = None

    def __call__(self, address: str, district: str) -> Coordinates | None:
        self._wait()
        query = urllib.parse.urlencode(
            {
                "q": f"{address}, {district}, {CITY}",
                "format": "jsonv2",
                "limit": "1",
                "countrycodes": "vn",
            }
        )
        request = urllib.request.Request(
            f"{SEARCH_URL}?{query}",
            headers={"User-Agent": self._user_agent, "Accept-Language": "vi"},
        )
        try:
            results = json.loads(self._fetch(request, self._timeout))
            lat = float(results[0]["lat"])
            lng = float(results[0]["lon"])
        except (OSError, http.client.HTTPException, ValueError, LookupError, TypeError):
            return None
        finally:
            self._last_request = self._clock()
        return (lat, lng) if in_city(lat, lng) else None

    def _wait(self) -> None:
        if self._last_request is None:
            return
        remaining = self._min_interval - (self._clock() - self._last_request)
        if remaining > 0:
            self._sleep(remaining)
