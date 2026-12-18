# locate-by-new-ward

Created: 2026-12-18 · Updated: 2026-12-18

| Status | Date | Decision |
| --- | --- | --- |
| accepted | 2026-12-18 | A restaurant's area is its new ward or commune, and it also keeps its old district so people can still search by the old name |

## What forced this decision

Since 1 July 2025 Vietnam has two levels of local government. Ho Chi Minh City, merged with Bình Dương and Bà Rịa–Vũng Tàu, has 168 commune-level units and no districts: 113 wards, 54 communes, and the Côn Đảo special zone, under Resolution 1685/NQ-UBTVQH15. The PRD and the import template used districts. People, the owner included, still say "Quận 3", and the restaurant sheet records old districts.

## Options considered

| Option | Why it was rejected |
| --- | --- |
| Keep districts | They no longer exist, and new addresses and OpenStreetMap use wards |
| New wards only | "Ăn gì ở Quận 3" would always need a follow-up question |
| New wards plus a table from each old district to the new wards it fed | Some new wards were formed from wards of two old districts, so the table would return restaurants from the wrong side of a boundary |

## What was chosen

Each restaurant has `ward`, required and one of the 168 names in `apps/backend/app/areas.py`, taken from Resolution 1685, and `old_district`, optional and one of the old district names in the same file. A profile's default area and a message may name either. A ward matches `ward`; an old district matches `old_district`. OpenStreetMap already uses the new wards, so the cleaning step gets a restaurant's ward by reverse geocoding its coordinates.

Source: `docs/PRD.md`, `docs/technical-design.md`

## What becomes easier now

Areas match current official addresses, and old district names keep working for the restaurants whose old district is known.

## What becomes harder now

A restaurant added without an old district cannot be found by an old district name. The ward list is long, so the profile form needs a searchable picker.

## What is now hard to reverse

The ward and old district columns and the profile's area fields.

## Sources

The 168 names in `apps/backend/app/areas.py` were extracted on 2026-12-18 from the official text of the resolution: the 162 units formed in Điều 1, the Côn Đảo special zone, and the five units left unchanged that Điều 1, khoản 164 names.

- Resolution 1685/NQ-UBTVQH15, official text (PDF): https://cdn.nhandan.vn/files/e70845a880b345e63e238f69b14c96bc3640cce9213bbb6831432538bafffd2498597e32782383224d0302abaa9e78b6/1685-tp-hcm.pdf
- VOV, full text and summary, 113 wards, 54 communes, 1 special zone: https://vov.vn/chinh-tri/tphcm-co-168-dvhc-cap-xa-gom-113-phuong-54-xa-va-1-dac-khu-sau-khi-sap-xep-post1207660.vov
- Thư viện Pháp luật, the resolution and its effective date: https://thuvienphapluat.vn/banan/tin-tuc/nghi-quyet-1685-nq-ubtvqh-15-chinh-thuc-168-don-vi-hanh-chinh-cap-xa-cua-tphcm-16568.html
- Ho Chi Minh City government portal, addresses of the 168 new units from 1 July 2025: https://tphcm.chinhphu.vn/dia-chi-tru-so-168-phuong-xa-moi-o-tphcm-tu-ngay-1-7-101250626094828113.htm

OpenStreetMap already returning the new wards was checked on 2026-12-18 by reverse geocoding three points through Nominatim, which gave Phường Bến Thành, Phường Xuân Hòa, and Phường Bình Thạnh with no district level.

## Related

- [Geocode with Nominatim](2026-12-18-geocode-with-nominatim.md)
- [Glossary](../GLOSSARY.md)
