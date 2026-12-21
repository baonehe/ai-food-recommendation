import json
import urllib.parse
import urllib.request

import pytest

from app.geocoding import NominatimGeocoder


class FakeClock:
    def __init__(self) -> None:
        self.now = 100.0
        self.slept: list[float] = []

    def __call__(self) -> float:
        return self.now

    def sleep(self, seconds: float) -> None:
        self.slept.append(seconds)
        self.now += seconds


def fetch_returning(body: bytes, seen: list[urllib.request.Request]):
    def fetch(request: urllib.request.Request, timeout: float) -> bytes:
        seen.append(request)
        return body

    return fetch


def geocoder_returning(body: bytes, seen: list[urllib.request.Request]) -> NominatimGeocoder:
    clock = FakeClock()
    return NominatimGeocoder(
        "test-agent/1", fetch=fetch_returning(body, seen), clock=clock, sleep=clock.sleep
    )


def test_a_result_inside_the_city_is_returned() -> None:
    seen: list[urllib.request.Request] = []
    geocoder = geocoder_returning(json.dumps([{"lat": "10.78", "lon": "106.69"}]).encode(), seen)

    assert geocoder("1 Đường Thử Nghiệm", "Phường Xuân Hòa") == (10.78, 106.69)
    [request] = seen
    assert request.get_header("User-agent") == "test-agent/1"
    query = urllib.parse.parse_qs(urllib.parse.urlsplit(request.full_url).query)
    assert query == {
        "q": ["1 Đường Thử Nghiệm, Phường Xuân Hòa, Thành phố Hồ Chí Minh, Việt Nam"],
        "format": ["jsonv2"],
        "limit": ["1"],
        "countrycodes": ["vn"],
    }
    assert request.full_url.startswith("https://nominatim.openstreetmap.org/search?")


@pytest.mark.parametrize(
    "body",
    [
        json.dumps([{"lat": "21.03", "lon": "105.85"}]).encode(),
        b"[]",
        b"not json",
        json.dumps([{"lat": "x", "lon": "106.69"}]).encode(),
        json.dumps({"error": "busy"}).encode(),
    ],
)
def test_no_usable_result_gives_none(body: bytes) -> None:
    assert geocoder_returning(body, [])("1 Đường Thử Nghiệm", "Quận 3") is None


def test_a_network_failure_gives_none() -> None:
    def fail(request: urllib.request.Request, timeout: float) -> bytes:
        raise TimeoutError

    assert NominatimGeocoder(fetch=fail)("1 Đường Thử Nghiệm", "Quận 3") is None


def test_requests_are_at_least_one_second_apart() -> None:
    clock = FakeClock()
    body = json.dumps([{"lat": "10.78", "lon": "106.69"}]).encode()
    geocoder = NominatimGeocoder(fetch=fetch_returning(body, []), clock=clock, sleep=clock.sleep)

    geocoder("a", "Quận 1")
    clock.now += 0.25
    geocoder("b", "Quận 1")
    clock.now += 3
    geocoder("c", "Quận 1")

    assert clock.slept == [0.75]
