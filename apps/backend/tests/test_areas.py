from app.areas import OLD_DISTRICTS, WARDS


def test_wards_follow_resolution_1685() -> None:
    assert len(WARDS) == len(set(WARDS)) == 168
    assert sum(name.startswith("Phường ") for name in WARDS) == 113
    assert sum(name.startswith("Xã ") for name in WARDS) == 54
    assert [name for name in WARDS if name.startswith("Đặc khu ")] == ["Đặc khu Côn Đảo"]


def test_old_districts_do_not_overlap_wards() -> None:
    assert len(OLD_DISTRICTS) == len(set(OLD_DISTRICTS))
    assert not set(OLD_DISTRICTS) & set(WARDS)
