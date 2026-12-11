# premium

The one premium check and the free plan's limits (PREMIUM-1, 30 Nov 2026).

- `api/premium.ts`: `fetchMyPremium()` calls `my_premium()`, which says whether premium is open to everyone, which features this writer can use and the free plan's limits. Since OPEN-SIGNUP it also gives `proUntil` and `proReason`: the free Pro the first members get (24 months after an invite link, 12 months for joining by 31 Dec 2026), which `can_use_premium()` counts through `is_premium_writer()`. `freeLimitHint` is the hint the database raises when an add is refused at a free limit.
- `hooks/usePremium.ts`: `usePremium(feature)` (can this writer use it, and is it open to everyone while we test) and `useFreeLimit(kind, count)` (where a list stands against its free limit).
- `components/PremiumTestNotice.tsx`: "Free while we test." beside every premium feature while `premium_open_to_all` is on (boards E39, E40, E43, D22).
- `components/PremiumNote.tsx`: the Premium note shown instead of a premium feature once premium closes (board E44).
- `components/FreeLimitNotice.tsx`: the count against the free limit above a list ("3 of 5 characters"); says nothing while premium is open to all, unless the list is already over the limit.
- `components/FreeLimitRefusal.tsx`: the plain message when the database refused an add at the limit.
- `components/PlanSettingsSection.tsx` and `PlanCompareTable.tsx`: Settings › Plan (NEWLOOK-12a, board J27): the member's plan (Free, or free Pro until a date and why), "Free while we test." while premium is open to all, and Compare plans, a table of Free, Pro and Premium with the prices of 2 Dec 2026 from the locale files. No button buys anything: there are no payments until the company exists.

The database is the boundary: every limit is checked in the add functions (`create_story_character`, `create_bible_entry`, `add_story_idea`, `add_character_detail`, `add_plan_act`), never only on screen. Nothing already made is hidden or deleted. Ads are not part of this check.
