# Guess the title, the writer's side

An adult writer puts up to three paragraphs of a story into "Guess the title" on the home page (story S1-E11-114; asked by Robert, 25 Dec 2026; boards D24 and D24b by Sasha). Everything sits behind the `guess_game_members` switch, which stays off until the Privacy notice has its line, Vera has said yes and Robert has seen the writer's page.

The rules live in the database (`supabase/migrations/…_s1_e11_114_members_in_the_guess_game.sql`), agreed with Vera (PRIVACY) and Laura (LEGAL) on 25 Dec 2026: who can pick, which paragraphs fit, and who sees them. The page only shows what the database answers. The words are never stored: the game reads them from the chapter each time, so an edited paragraph leaves the game by itself.

- `components/GuessGameRow.tsx`: the row in Story settings, "Comments and sharing". "Stop showing" works at once.
- `components/GuessGamePage.tsx`: `/write/s/:storySlug/settings/guess-the-title`, with `ParagraphPicker.tsx` (the chapter and its paragraphs) and `GuessPreview.tsx` (the card of the home page).
- `hooks/useGuessGame.ts` and `api/guessGame.ts`: the state, the yes and the stop.

The game itself is in `src/features/website/components/landing/` (`LandingPassagePanel.tsx`). The first paragraph on the home page is always from a classic. A member's paragraph can come only after "Another one", so it is never in the page that search engines read.

Texts: `src/locales/<language>/guessGame.json`, only on the website for now.

Tests: `components/GuessGamePage.test.tsx`, `components/GuessGameRow.test.tsx`, `e2e/guess-game-members.spec.ts` and `supabase/tests/database/777`.
