from dataclasses import dataclass


@dataclass(frozen=True)
class Shift:
    opens_min: int
    closes_min: int


@dataclass(frozen=True)
class Dish:
    name: str
    dish_type: str
    vegetarian: bool
    price_min: int | None
    price_max: int | None
    spice_level: int


@dataclass(frozen=True)
class Restaurant:
    code: str
    name: str
    address: str
    ward: str
    old_district: str | None
    lat: float | None
    lng: float | None
    shifts: tuple[Shift, ...] | None
    style: str
    note: str | None
    dishes: tuple[Dish, ...]


DISH_TYPES: tuple[str, ...] = (
    "Món nước",
    "Món khô",
    "Cơm",
    "Bánh mì",
    "Lẩu",
    "Món cuốn",
    "Ăn vặt",
    "Tráng miệng",
    "Đồ uống",
    "Fastfood",
)

RESTAURANT_STYLES: tuple[str, ...] = (
    "Bình dân",
    "Không gian đẹp",
    "Nhậu",
)

LAT_RANGE = (8.5, 11.6)
LNG_RANGE = (106.2, 107.7)


def in_city(lat: float, lng: float) -> bool:
    return LAT_RANGE[0] <= lat <= LAT_RANGE[1] and LNG_RANGE[0] <= lng <= LNG_RANGE[1]
