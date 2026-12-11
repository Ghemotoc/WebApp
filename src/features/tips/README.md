# Tips for new members

Board A16 of the website new look: the Home box "New here? Three things worth knowing" for a member's first two weeks, and seven small plum hints in place, each with one Got it. Copy and rules come from the doc "Content: tips for new members" (approved by Robert on 5 Dec 2026, 11:13 UTC, with no analytics events). Built as the A16 feature pull request after the page bundles (board-fixes row "New look A16 tips for new members").

- `api/memberHints.ts`: reads `my_member_hints()` (the staff switch, the day the account was made, today and each tip's state) and writes `note_member_hint_shown()` (a hint showed today, once a day) and `close_member_hint()` (Got it, Hide these tips, or the thing it explains was used). The keys are `home_tips` and the seven hints: `read_genres` (H1, Read), `story_comments` (H2, story settings), `story_stats` (H3, Story stats), `editor_drafts` (H4, the chapter editor), `comment_box` (H5, the comment box), `profile_safety` (H6, someone else's profile) and `write_guides` (H7, Write).
- `lib/hintRules.ts`: when each one shows. The Home box from day 1 to day 14 after joining; a hint while it is open, at most three visits (days, Romania time) without an answer; nothing while staff have the switch off or for a staff account.
- `hooks/useMemberHints.ts`: the state for the signed-in member (one query, kept for the visit), with `useCloseHint` and `useNoteHintShown`, which update the cache at once.
- `hooks/useHintTurn.ts`: one hint at a time on a page; when two could show, the first in the page goes now and the other waits for a later visit.
- `hooks/useStopHint.ts`: closes a hint without a word when the member uses the thing it explains (picks a genre shelf, changes who may comment, opens a guide).
- `components/HomeTips.tsx` and `LazyHomeTips.tsx`: the Home box, loaded only when it may show.
- `components/MemberHint.tsx` and `HintSlot.tsx`: one hint, a `role="note"` linked to the control it explains with `aria-describedby`; Got it puts the focus on that control. HintSlot loads it lazily, for signed-in members only.
- Staff switch the tips in Staff › Hub (`WritingDaysSection`, flag `member_tips`, `admin_set_writing_feature_shown()`).
- Tests: `supabase/tests/database/490-member-hints.test.sql`, `lib/hintRules.test.ts`, `hooks/useHintTurn.test.tsx`, `e2e/member-tips.spec.ts`. The seed keeps the switch off, so the older end-to-end tests see pages without tips.
