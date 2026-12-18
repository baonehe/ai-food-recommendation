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


@dataclass(frozen=True)
class Restaurant:
    code: str
    name: str
    address: str
    district: str
    lat: float | None
    lng: float | None
    shifts: tuple[Shift, ...] | None
    style: str
    note: str | None
    dishes: tuple[Dish, ...]


DISTRICTS: tuple[str, ...] = (
    "Quận 1",
    "Quận 2",
    "Quận 3",
    "Quận 4",
    "Quận 5",
    "Quận 6",
    "Quận 7",
    "Quận 8",
    "Quận 9",
    "Quận 10",
    "Quận 11",
    "Quận 12",
    "Quận Bình Thạnh",
    "Quận Bình Tân",
    "Quận Gò Vấp",
    "Quận Phú Nhuận",
    "Quận Tân Bình",
    "Quận Tân Phú",
    "Thủ Đức",
    "Huyện Bình Chánh",
    "Huyện Cần Giờ",
    "Huyện Củ Chi",
    "Huyện Hóc Môn",
    "Huyện Nhà Bè",
)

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

LAT_RANGE = (10.3, 11.2)
LNG_RANGE = (106.3, 107.1)


def in_city(lat: float, lng: float) -> bool:
    return LAT_RANGE[0] <= lat <= LAT_RANGE[1] and LNG_RANGE[0] <= lng <= LNG_RANGE[1]
