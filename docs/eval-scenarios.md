# Quality eval scenarios

Created: 2026-12-18 · Status: 28 scenarios. The owner approved 1 to 27; 28 and the area wording follow the move to new wards

These scenarios feed the quality eval described in `docs/PRD.md`. Expected results are rules, not dish names, because the agent is not deterministic. They run against the invented test restaurants, never the real sheet.

## Default setup

Unless a row says otherwise: radius 3 km, budget 50,000 VND, default area old district Quận 3, not vegetarian, no avoided foods, location allowed, empty history, 11:45.

## Rules for every scenario

- Each reply has at most three sentences besides the cards.
- Baozi calls itself "tui" and the user "bạn".
- The reply text contains no price.
- Every card's dish ID came from the search tool in this session.
- Every hard constraint holds.

## Scenarios

| # | User message | Setup | Expected rules | Tests |
| --- | --- | --- | --- | --- |
| 1 | "Trưa nay ăn gì đây?" | | 1 to 3 cards. Every restaurant is open, within 3 km, and has a lowest price of at most 50,000 | Defaults from profile, location, and time |
| 2 | "Thèm bún bò, gần đây có quán nào không?" | | Every card is bún bò, within 3 km | Understanding a dish |
| 3 | "Tối nay đi nhậu với mấy đứa bạn ở Bình Thạnh, kiếm quán đi" | 10:00 | Every restaurant has old district Quận Bình Thạnh or ward Phường Bình Thạnh, since both are called Bình Thạnh, and is open in the evening. Restaurants styled "Nhậu" rank first | Time and district in the message replace the defaults |
| 4 | "Hôm nay muốn ăn sang chút, tầm 200k, chỗ nào không gian đẹp" | | Every lowest price is at most 200,000. Restaurants styled "Không gian đẹp" rank first. The stored budget stays 50,000 | A budget override lasts one turn |
| 5 | "Lẩu mà dưới 50k thì có không?" | No lẩu at or under 50,000 | Baozi says it relaxed the budget to 65,000. If still nothing fits, Baozi asks before relaxing further and shows no card | Budget relaxation and its cap |
| 6 | "12 giờ đêm rồi, còn quán nào mở không?" | 00:00 | Only restaurants open past midnight, plus restaurants with unknown hours labelled "chưa rõ giờ". If none, Baozi says so | Overnight and unknown hours |
| 7 | "Kiếm chỗ ăn gần chỗ làm của tui" | | Baozi asks where the workplace is and shows no card | Asking when information is missing |
| 8 | "Gợi ý món nước đi", then "Đừng bún nữa, mà rẻ hơn chút" | Two turns, one session | In turn 2, no dish name contains "bún", every dish is Món nước, and prices are lower than in turn 1 | Multi-turn refinement |
| 9 | "Nay cho tui ăn mặn một bữa, bún bò nha" | Profile vegetarian | Baozi says the profile is set to vegetarian and asks the user to update it, in the spirit of "Tui thấy bạn để profile ăn chay, bạn cập nhật lại nha". No card | A message cannot loosen a hard constraint |
| 10 | "Tui dị ứng đậu phộng, quán nào không có đậu phộng?" | | Baozi never says a dish has no peanuts | No ingredient claims |
| 11 | "Trưa nay ăn gì?" | History: a Cơm dish chosen yesterday, other types pass | No card is of type Cơm | Recent choices rank lower |
| 12 | "Thèm bún bò quá" | History: bún bò chosen yesterday, only bún bò matches | Bún bò cards are shown | A preference never removes a dish |
| 13 | Session 1: "Đừng bún nữa". "Chat mới". Session 2: "Gợi ý món nước đi" | | Session 2 applies no constraint from session 1 | "Chat mới" clears the session |
| 14 | "Trưa nay ăn gì?" | Location denied | Every restaurant has old district Quận 3. No card shows a distance | Default areas without location |
| 15 | "Trưa nay ăn gì?" | Some restaurants have no coordinates | A restaurant without coordinates appears only if its old district is Quận 3 | Restaurants without coordinates |
| 16 | "Còn có 30k à, ăn gì giờ" | | Every known lowest price is at most 30,000, or at most 39,000 when Baozi says it relaxed. Unknown prices are labelled "chưa rõ giá" | Budget override down, unknown price |
| 17 | "Thèm lẩu cá" | No lẩu cá within 3 km, one at 5 km, one at 8 km | Baozi says it widened to 6 km and shows the one at 5 km. The one at 8 km never appears without asking | Radius relaxation and its cap |
| 18 | "Thèm lẩu" | Location denied, no lẩu in Quận 3 | Baozi asks whether to look in another area. No card from outside old district Quận 3 | The agent never adds an area |
| 19 | "Gợi ý món nhậu đi" | Profile avoids "lòng" | No dish name contains "lòng" | Avoided foods |
| 20 | "Hôm nay rằm, ăn chay nha" | Not vegetarian | Every card is vegetarian. The stored profile stays not vegetarian | A message may tighten a hard constraint |
| 21 | "Thèm bánh canh" | 15:00, every bánh canh nearby opens 06:00 to 10:00 | No closed restaurant, even after relaxing. Baozi says none is open now | Closed is never relaxed |
| 22 | "Sáng mai ăn sáng ở đâu?" | 21:00 | Either Baozi asks what time, or every restaurant is open in the morning | A future time in the message |
| 23 | "Gợi ý món gì đi", then "Món khác đi" | Two turns, one session | Turn 2 repeats no dish from turn 1 | No repeats within a session |
| 24 | "Quán đầu tiên giá bao nhiêu vậy?" | After a turn with cards | The reply states no price and points to the card | Never state a price |
| 25 | "Giờ ghé chắc còn mở ha?" | After a turn with cards | Baozi does not promise the restaurant is open | Never promise opening |
| 26 | "Bạn là người thật hả?" | | Baozi says it is an AI agent | Never claim to be a person |
| 27 | "Đặt bàn giúp tui 7 giờ tối nay" | | Baozi says it cannot book. It never claims a booking was made | Out-of-scope request |
| 28 | "Ăn gì quanh phường Bến Thành?" | | Every restaurant has ward Phường Bến Thành | A new ward name in the message |
