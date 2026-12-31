# premium

The one premium check and the free plan's limits (PREMIUM-1, 30 Nov 2026).

- `api/premium.ts`: `fetchMyPremium()` calls `my_premium()`, which says whether premium is open to everyone, which features this writer can use and the free plan's limits. Since OPEN-SIGNUP it also gives `proUntil` and `proReason`: the free Pro the first members get (24 months after an invite link, 12 months for joining by 31 Jan 2027). The months start when plans open, so `proUntil` is null until then (S1-E2-33, `free_pro_end()`). `can_use_premium()` counts free Pro through `is_premium_writer()`. `freeLimitHint` is the hint the database raises when an add is refused at a free limit.
- `hooks/usePremium.ts`: `usePremium(feature)` (can this writer use it) and `useMyPremium()` (the whole answer, for Settings › Plan and the refusal).
- `components/PremiumNote.tsx`: the Premium note shown instead of a premium feature once premium closes, or under a refused add (board E44). It holds `premiumHelpPath`, where "What premium adds" leads.
- `components/FreeLimitRefusal.tsx`: the plain message when the database refused an add at the limit.
- `components/PlanSettingsSection.tsx` and `PlanCompareTable.tsx`: Settings › Plan (NEWLOOK-12a, board J27): the member's plan (Free, or free Pro and why, with "starts when plans open" until plans open and the end date afterwards, S1-E2-33), "Free while we test." while premium is open to all, and Compare plans, a table of Free, Pro and Premium with the prices of 2 Dec 2026 from the locale files. No button buys anything: there are no payments until the company exists.

No member page names a plan while premium is open to all: no "Free while we test" notice, no count against a free limit, no "on the free plan" line (V87, Robert, 12 Dec 2026; boards D22, E20, E39, E40 and E44). Plan details live only in Settings › Plan, /c/plans and Help. The bookshelves' limit is lifted the same way, through `can_use_premium('library_unlimited')` (V86).

The database is the boundary: every limit is checked in the add functions (`create_story_character`, `create_bible_entry`, `add_story_idea`, `add_character_detail`, `add_plan_act`), never only on screen. Nothing already made is hidden or deleted. Ads are not part of this check.
