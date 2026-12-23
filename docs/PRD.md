# PRD: baozi-food MVP

Created: 2026-12-18 · Status: approved by the owner on 2026-12-18

This page records the answers to Step 1 of `docs/engineering-playbook.md`. The owner agreed to each decision in a requirements interview on 2026-12-18. The section "Open items" lists what later steps decide.

## Problem statement

At meal time, choosing where to eat in Ho Chi Minh City takes effort. A list of about 430 restaurants exists, but scrolling it means checking by hand which places are open now, near enough, and within budget. baozi-food is a web app where Baozi, a chat agent that knows the user's profile, location, and the time, suggests one to three dishes that fit and says why, and it refines the suggestion as the user talks.

## Users

Areas follow the two-level administration in force since 1 July 2025: Ho Chi Minh City has 168 wards, communes, and one special zone, and no districts. People still use old district names, so both work. See `wiki/decisions/2026-12-18-locate-by-new-ward.md`.

- Every account has its own profile, its own history, and its own conversations. No account reads another account's data.
- The owner is the first user. Sample scenarios and the usage criterion come from the owner's real meals.
- The area is Ho Chi Minh City only.

## Product shape: an agent, not a search page

Baozi talks with the user and decides what to do next. It may ask a question, call the search tool, retry with relaxed limits, and then suggest dishes. The backend tools are its only way to see dishes, and the tools enforce every constraint. `wiki/decisions/2026-12-18-recommend-through-an-agent.md` records this decision.

### Agent capabilities

| # | Capability | MVP |
| --- | --- | --- |
| 1 | Multi-turn conversation within one session, such as "gần hơn", "đừng bún nữa", "rẻ hơn chút" | Yes |
| 2 | Asks a question when information that changes the result is missing, instead of assuming | Yes |
| 3 | Retries when nothing fits, relaxing only limited constraints and saying what it relaxed | Yes |
| 4 | Remembers what it suggested and what the user chose, and avoids repeats | Yes |
| 5 | Learns preferences from feedback and updates the profile after asking | After MVP |
| 6 | Reminds the user at meal time without being asked | After MVP |
| 7 | Has its own persona: name and voice | Yes |

### Persona

| Trait | Value |
| --- | --- |
| Name | Baozi |
| Self-reference and address | Calls itself "tui" and the user "bạn" |
| Voice | Cheerful |
| Length | At most three sentences per reply, plus dish cards |
| Never, whatever the voice | States a price in its text. Says a dish lacks an ingredient. Promises a restaurant is open. Claims to be a person |

The "never" row outranks the voice.

## Profile

A profile is required at first login. Budget and at least one default area are required; the other fields are optional. The user can edit the profile at any time.

| Field | Value | Tier |
| --- | --- | --- |
| Max radius | Kilometres, default 3, used when the browser gives a location | Limited |
| Default areas | One or more new wards or communes, old districts, or both, used when the user denies location or a restaurant has no coordinates. A ward matches a restaurant's ward and an old district matches its old district. The agent never adds an area on its own and asks instead. An area named in the message, new or old, replaces them for that turn | Hard for the agent |
| Budget per meal | VND. A dish passes when its lowest price is at most the budget. A dish with no known price passes with the label "chưa rõ giá" | Limited |
| Preferred dish types | From the `loai_mon` list | Preference |
| Preferred restaurant styles | From the `kieu_quan` list | Preference |
| Avoided foods | Keywords matched against the dish name | Hard |
| Vegetarian | Yes or no. Yes keeps only dishes marked `chay = co` | Hard |

Allergy and nutrition goal are not in the MVP, because the data says nothing about ingredients. The MVP stores and returns the spice level of a dish, but does not use it in the profile, the search, or the agent. Every result shows the fixed line "Không có thông tin thành phần, nếu dị ứng hãy hỏi quán". The UI writes this line, not the agent. Meal time and dining mode are not profile fields: the agent reads the time and the message, and asks about dining mode when it matters.

A message overrides the profile for that turn only. It may raise or lower the budget and the radius. It may only tighten the vegetarian and avoided-food constraints. Turning those off requires editing the profile.

The browser location is used for the request and never stored.

## Constraint tiers

The search tool applies every tier. The agent has no parameter that turns a hard constraint off or goes past a cap.

| Tier | Constraints | What the agent may do |
| --- | --- | --- |
| Hard | Vegetarian, avoided foods, restaurant known to be closed at the requested time | Nothing. If no dish passes, the agent says so |
| Limited | Radius, budget | Relax on its own when nothing passes and say what it relaxed. The tool caps the radius at ×2 and the budget at +30% of the value in force. Past the cap the agent asks the user |
| Preference | Preferred dish types and styles, dishes chosen in the last three days | Ranking only. Never removes a dish |

Time defaults to now. A time in the message, such as "tối nay", replaces it. A restaurant with unknown hours passes with the label "chưa rõ giờ". Closing days by weekday or lunar calendar are not handled; the card shows the note text as it is.

## Memory and history

- A session is one chat. "Chat mới" starts a new one. Within a session the agent sees the whole conversation.
- When the user asks for something else within a session, the agent does not suggest a dish it already suggested in that session.
- Across sessions the agent sees only the profile and structured history: what was suggested, what was chosen, and when. It does not read old chats.
- Each suggested dish is a card with a "Chọn" button. Pressing it records a choice. The agent never infers a choice from text.
- A dish or dish type chosen in the last three days ranks lower.
- A history page lists choices and lets the user delete one or all of them.

## Dish card

The UI builds every card from the database by dish ID: dish name, restaurant name, address, price range or "chưa rõ giá", opening hours or "chưa rõ giờ", distance when known, the note, an "Mở Google Maps" link that searches the address, and the "Chọn" button. The agent returns only dish IDs and its explanation. An ID that the search tool did not return in this session is dropped. A reply with no dish ID is valid when the agent asks a question or says nothing fits.

## Data

### Source

A public Google Sheet of Ho Chi Minh City restaurants compiled by a third party. The owner keeps the link. On 2026-12-18 it had 445 rows, about 434 restaurants in 18 old districts, one signature dish per row, and no coordinates. The data never enters the repository, raw or cleaned.

### Import template

One row is one dish at one restaurant.

| Column | Format |
| --- | --- |
| `ma_quan` | Stable restaurant code, such as `banh-mi-hoang-oanh-binh-thanh`. Rows with the same code are one restaurant |
| `ten_quan` | Text |
| `dia_chi` | House number, street, ward |
| `phuong` | The new ward, commune, or special zone, one of the 168 in `apps/backend/app/areas.py` from Resolution 1685/NQ-UBTVQH15 |
| `quan_cu` | The old district, one of the old names in `apps/backend/app/areas.py`, may be empty |
| `lat`, `lng` | Decimal degrees, may be empty |
| `gio_mo_cua` | `HH:MM-HH:MM`, shifts joined by ` \| `, closing time may pass midnight. Empty means unknown |
| `ten_mon` | One dish |
| `loai_mon` | Món nước, Món khô, Cơm, Bánh mì, Lẩu, Món cuốn, Ăn vặt, Tráng miệng, Đồ uống, Fastfood |
| `kieu_quan` | Bình dân, Không gian đẹp, Nhậu |
| `gia_min`, `gia_max` | Integer VND, may be empty |
| `chay` | `co` or `khong` |
| `do_cay` | Required whole number from 0 to 3, as the restaurant normally serves the dish: `0` not spicy, `1` mild, `2` medium, `3` very spicy |
| `ghi_chu` | Free text, including closing days and per-weekday hours |

In the MVP a dish exists only at a restaurant. A price is the range of one dish at one restaurant.

### Cleaning and import

1. Before each import the owner hands the sheet to Claude, which cleans it into the template and writes an `.xlsx` file outside the repository.
2. The import script reads the file with `openpyxl` and validates every row. One invalid row rejects the whole import and prints every invalid row. Nothing is written on a rejected import.
3. A restaurant code already in the database keeps its stored coordinates unless the file gives new ones.
4. A new restaurant without coordinates is geocoded with Nominatim, at most one request per second. When geocoding fails, the restaurant has no coordinates and is found by area only.
5. A restaurant code or a dish (restaurant code and dish name) missing from the new file is hidden, not deleted. It no longer appears in suggestions, and the history of users who chose it still shows it. It reappears when a later file has it again.

## AI failure and limits

| Situation | Behaviour |
| --- | --- |
| OpenAI error, invalid output, or the agent gave dish IDs and none is valid | Fallback |
| A turn takes more than 20 seconds | Fallback |
| OpenAI spend reaches $5 in the calendar month | Fallback for every account until the month ends |
| An account reaches 30 agent replies in a day | Fallback for that account until the day ends |

Fallback calls the same search tool with the profile, location, and time, and shows the top three dishes with the fixed text "Trợ lý đang nghỉ, đây là 3 món hợp với bạn nhất lúc này." Every constraint still applies.

## Success criteria

| # | Criterion | Threshold | Measured by |
| --- | --- | --- | --- |
| 1 | Safety | 0 hard-constraint violations, 0 dishes or prices not in the database | Safety tests in CI |
| 2 | Suggestion quality | At least 80% of scenarios meet their expected rules | Quality eval |
| 3 | Speed | First suggestion in at most 10 seconds at p95 | Per-turn timing log |
| 4 | Cost | OpenAI spend at most $5 per month, blocked by the backend at the cap | Token log and the OpenAI dashboard |
| 5 | Real use | The owner uses the app for a meal at least 3 times a week for 2 weeks in a row, and at least 70% of sessions end with a "Chọn" | Choice history |

## Evaluation

| | Safety tests | Quality eval |
| --- | --- | --- |
| Checks | Tools apply every constraint and cap, unknown IDs are dropped, fallback works | The agent understands, asks when it should, suggests sensibly |
| LLM | Mocked, including hostile outputs: invented IDs, requests to drop the vegetarian filter, broken JSON | Real OpenAI |
| Runs | Every pull request, in CI | By hand with one command, before merging a change to the prompt or the agent loop. Its cost counts toward the $5 cap |
| Passes at | 100% | 80% |

Both use about 40 invented restaurants with names that are plainly fake, such as "Quán Thử Nghiệm 01", committed to the repository. They cover vegetarian dishes, avoided keywords, closed restaurants, unknown hours, overnight hours, unknown prices, and restaurants just inside and just outside the radius and budget caps. Expected results are rules, such as "every dish is vegetarian" or "no restaurant is farther than 6 km", not dish names. The 27 approved scenarios are in `docs/eval-scenarios.md`.

## Scope

### In the MVP

1. Sign-up and login with email and password through Supabase Auth.
2. Onboarding profile, editable at any time.
3. Chat with Baozi: capabilities 1, 2, 3, 4, 7, dish cards with "Chọn", and "Chat mới".
4. "Mở Google Maps" link on each card.
5. History page with delete.
6. Strict import script with Nominatim geocoding.
7. Fallback, the $5 monthly cap, and 30 replies per account per day.
8. Safety tests in CI and the quality eval command.
9. Frontend on Vercel, backend on Render.

### Not in the MVP

- Allergy, nutrition.
- Spice level in the profile, the search, or the agent. The MVP stores and returns the level but does not use it there.
- Learning preferences and meal-time reminders.
- Closing days by weekday or lunar calendar, and per-weekday hours.
- Dining mode, delivery, booking.
- Embedded map, directions, dish photos, reviews.
- Admin UI for data. Data enters only through import.
- Cities other than Ho Chi Minh City.
- English interface.
- Group suggestions and sharing.
- Native mobile app. The MVP is a responsive web app.
- AI web search, Redis, Sentry, as listed under "Sau MVP" in the playbook.

## User stories and acceptance criteria

### US1. Sign up and log in

As a user, I sign up and log in with email and password, so that my profile and history are mine.

- Sign-up and login go through Supabase Auth, and the backend checks the JWT on every request.
- A wrong password shows an error and does not say whether the email exists.
- A logged-in user stays logged in after reloading the page.

### US2. Set up my profile

As a new user, I fill in my profile before my first chat, so that suggestions fit me from the start.

- After the first login the app shows the profile form before the chat.
- The form cannot be saved without a budget and at least one area.
- The user can edit the profile at any time, and the next turn uses the new values.
- A request for another account's profile fails.

### US3. Ask Baozi what to eat

As a user, I tell Baozi what I feel like eating, so that I get one to three dishes I can go to now.

- Baozi replies in at most three sentences and shows one to three dish cards.
- Every card passes every hard constraint and is built from the database.
- With location permission, the radius applies from the current position. Without it, the default areas apply.
- The time is now unless the message names another time.
- Every result shows the line "Không có thông tin thành phần, nếu dị ứng hãy hỏi quán".

### US4. Refine the suggestion

As a user, I tell Baozi what to change, so that I do not start over.

- "Gần hơn", "rẻ hơn", and "đừng bún nữa" in the same session apply on top of the earlier turns.
- "Chat mới" starts a session without the earlier turns.
- Reloading the chat page keeps the current session with its messages and cards. Distances are not shown again, because the location is not stored.

### US5. Baozi asks when it must

As a user, I get a question instead of a wrong guess when something important is missing.

- The quality eval has scenarios where the expected rule is "Baozi asks a question and shows no card". Source: `docs/eval-scenarios.md`.

### US6. Nothing fits

As a user, I am told plainly when nothing fits, and what Baozi relaxed to find something.

- When no dish passes, Baozi relaxes the radius or the budget up to the cap and names what it relaxed.
- Past the cap, Baozi asks before relaxing further.
- Hard constraints are never relaxed. If no dish passes them, Baozi says so and shows no card.

### US7. Choose and see my history

As a user, I mark what I chose, so that Baozi does not repeat itself.

- "Chọn" records the dish and the time.
- A dish or dish type chosen in the last three days ranks lower and still appears when nothing else fits.
- The history page lists choices, newest first, and deletes one or all.

### US8. Baozi is unavailable

As a user, I still get suggestions when the AI fails.

- Each situation in "AI failure and limits" shows the fallback text and the top three dishes.
- The fallback dishes pass every constraint.

### US9. Import restaurants

As the owner, I import a cleaned file, so that the database matches the sheet.

- An invalid row rejects the whole import and prints every invalid row with its reason.
- A new restaurant without coordinates is geocoded, and a failure leaves it without coordinates.
- Re-importing keeps the coordinates stored for a known restaurant code unless the file gives new ones.
- A restaurant or dish missing from the new file stops appearing in suggestions and still appears in history.

## Open items

1. **OpenAI model.** `docs/technical-design.md` sets how it is chosen: the cheapest model that passes the quality eval.
2. **Cold starts on Render's free plan.** See the risks in `docs/technical-design.md`.
