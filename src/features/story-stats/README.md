# story-stats

The Story stats page, for one story or every story of the writer (PREMIUM-4, 30 Nov 2026; boards D22 premium and D23 free).

- `api/storyStats.ts`: `fetchStoryStats()` calls `story_stats()`; the database lets only the writer read them, and every number is a total with null for "fewer than 5".
- `hooks/useStoryStats.ts`: the numbers for a story and period; `hooks/useStatsView.ts`: each section's Chart or Table choice.
- `lib/statsPeriods.ts`: the periods and the Romanian days each covers, and the period before. `lib/statsCsv.ts`: the CSV made in the browser. `lib/hoursGrid.ts`: the Best time to publish shading. `lib/statsNames.ts`: country and edition names.
- `components/StoryStatsPage.tsx` at `/write/stats` and `/write/stats/<story>`; `StatsFilters` (story, period, two dates, compare), `StatsTotals`, `StoryStatsBody` (premium sections, or the free Chapters table alone), and one component per section.

While premium is open to all (`premium_open_to_all`), everyone sees the premium page, with no plan notice; the free page names no premium section either (V87, Robert, 12 Dec 2026: no member page says what comes with premium). The premium sections come back null from the database for a free writer once premium closes, so the page can't show them by mistake. Where a read started is counted with the read as one of six words (`src/features/reading/lib/readSource.ts`); no web address or referrer is ever sent.
