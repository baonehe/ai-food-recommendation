# Glossary

Created: 2026-11-03 · Updated: 2026-12-23

## Terms

| Term | Meaning here | Source |
| --- | --- | --- |
| Profile | One account's food settings: max radius, default areas, budget per meal, preferred dish types, preferred restaurant styles, avoided foods, vegetarian | `docs/PRD.md`, agreed with the project owner on 2026-12-18 |
| Hard constraint | A constraint the search tool always applies and the agent can never relax: vegetarian, avoided foods, and a restaurant known to be closed at the requested time | `docs/PRD.md` |
| Limited constraint | A constraint the agent may relax when nothing fits, up to a cap the tool enforces: radius up to ×2, budget up to +30% | `docs/PRD.md` |
| Preference | A profile or history signal that only changes ranking and never removes a dish | `docs/PRD.md` |
| Candidate list | The dishes the search tool returns after constraints and ranking. The agent may pick and explain only dishes in this list | `docs/engineering-playbook.md`, project-wide rule 5 |
| Spice level | How spicy a dish is as the restaurant normally serves it: `0` not spicy, `1` mild, `2` medium, `3` very spicy. Stored and returned, not used by the profile, the search, or the agent in the MVP | `docs/PRD.md` |
| Price | The price range of one dish at one restaurant, in VND, possibly unknown. A dish has no price on its own | `docs/PRD.md` |
| baozi-food | The product's name, written in lowercase. The repository is still named `ai-food-recommendation` | Agreed with the project owner on 2026-12-18 |
| Baozi (agent) | The chat agent inside baozi-food. It calls itself "tui" and the user "bạn" | `docs/PRD.md` |
| Baozi (plugin) | The development tooling plugin this repository uses. Unrelated to the agent | Commit 5349df6 |
| Session | One chat with the agent. "Chat mới" starts a new one | `docs/PRD.md` |
| Choice | A dish the user marked with "Chọn" | `docs/PRD.md` |
| Fallback | The answer the backend gives without the LLM: the top three dishes from the search tool and a fixed text | `docs/PRD.md` |
| Restaurant code | `ma_quan`, the stable key that identifies a restaurant across imports | `docs/PRD.md` |
| Ward | One of Ho Chi Minh City's 168 commune-level units since 1 July 2025: a phường, a xã, or the Côn Đảo special zone | Resolution 1685/NQ-UBTVQH15, `apps/backend/app/areas.py` |
| Old district | The district a restaurant was in before 1 July 2025, such as Quận 3. Kept so people can search by the old name | `wiki/decisions/2026-12-18-locate-by-new-ward.md` |
| Area | A ward or an old district, as used in the profile's default areas and in messages | `docs/PRD.md` |

## Words we stopped using

| Old word | Use instead | Why |
| --- | --- | --- |
| Hard filter | Hard constraint | Allergy and diet were hard filters. Allergy left the MVP, and the tiers now have three names |

## Related

- [Architecture](ARCHITECTURE.md)
- [Recommend through an agent](decisions/2026-12-18-recommend-through-an-agent.md)
