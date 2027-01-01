# forums

The forums: categories, forums and subforums, the forum index and one forum's page, and the
staff page where the owner and admins add, name, order, pin and remove them (bundle FORUMS-1,
part a; story S1-E8-01; board 5.1 Forums), and the threads and posts in them (part b; story
S1-E8-02; board 5.2 Forum thread).

- `api/forumIndex.ts`: `forum_index()`, the index in one language (anyone).
- `api/forumPostingRules.ts`, `hooks/useForumPostingRules.ts`: a forum's posting hint and word
  limit for New thread (F04).
- `lib/forumTree.ts`: the order (pinned categories first, then by latest activity, Q45), the
  forums inside one forum and the breadcrumb path.
- `hooks/useForumIndex.ts`: the index, cached per language.
- `components/ForumsPage.tsx` (`/forums`): `ForumCategorySection` → `ForumRow` (`ForumLatestPost`),
  and `ForumRulesCard`.
- `components/ForumPage.tsx` (`/forums/:forumSlug`): `ForumBreadcrumb`, the forums inside it and
  `ThreadList` (`ThreadRow`), with the index's side column (`NewForYou`, `SpacesCard`,
  `ForumRulesCard`).
- Liquid glass (bundle G8a; boards Forums, Forum, ForumThread, ForumNew): the large `page-title`
  on every forum page with its actions at the heading's right, glass "Mark as read" pills with a
  tick, glass buttons for a post's actions and the rules card beside the new-thread form.
- The simplified index (CALM-7c, board simplified/New-Together): `ForumsPage` has
  categories without cards (`ForumCategorySection`: a
  heading row with "Mark as read" as a text button, hairline `ForumRow`s with meta lines and an
  8 px `UnreadDot`), and a 300 px side column where only `NewForYou` sits on a box; `SpacesCard`
  and `ForumRulesCard` sit on the page. Its header is the
  shared `PageHeader` since S1-E20-01 (board R2-TogetherSmall): no count above the title, the
  search under the line, "Start a thread" and "Mark as read" at the right.
- Threads and posts (part b): `api/forumThreads.ts` (`forum_thread_list()`, `forum_thread()`),
  `api/forumWrites.ts` (start, reply, edit, delete, earlier versions), `hooks/useForumThreads.ts`,
  `hooks/useForumWrites.ts`, `lib/forumFailures.ts`, `lib/forumDates.ts`, `lib/forumPeople.ts`;
  `components/NewThreadPage.tsx` (`/forums/:forumSlug/new`) and `components/ThreadPage.tsx`
  (`/forums/:forumSlug/:threadNumber?post=N`) with `ThreadHeader`, `ForumPostCard`
  (`ForumPostText`, `PostActions`, `PostEditForm`, `PostHistory`), `ReplyForm`, `PostEditor` and
  `ThreadSidePanel`.
- Quotes and the quick reply (S1-E8-03, FORUMS-1c): `hooks/useQuotePicks.ts`,
  `components/ForumQuoteBlock.tsx`, `lib/forumAddresses.ts`; "Quote" and "Add to quotes" in
  `PostActions`, the picked quotes in `ReplyForm`.
- Read and unread (S1-E8-04, FORUMS-1d): `api/forumReads.ts`, `hooks/useForumReads.ts`,
  `MarkReadButton.tsx` and `NewForYou.tsx`; rows say "New posts" (a forum) or "2 new" (a thread,
  `new_count` from `forum_thread_summary_json()`, NEWLOOK-9b) in words, with no dot.
- The new look (NEWLOOK-9b, boards F01 Together, F02 forum search, F03 one forum): `ForumsPage`
  with a 400 px side column (`NewForYou`, `TogetherPrompt`, `SpacesCard`, `ForumRulesCard`),
  `ForumSearchPage` with `ForumSearchFilters` ("Narrow it down"), and `ForumPage` with a header
  (`NewThreadLink`, `MarkReadButton` with a tick), the subforums, `ThreadList` (sorted by
  `ThreadSortSegments`, rows by `ThreadRow`: starter's circle, meta line, replies and new count)
  and "Before posting here" in the side column.
- Sticky, locked and "Don't bump" (S1-E8-05, FORUMS-1e): `api/forumModeration.ts`,
  `hooks/useForumModeration.ts`, `components/ThreadModeration.tsx` (moderators only) and
  `LockedThreadNote.tsx`; the pills in `ThreadRow` and "Don't bump" in `ReplyForm`.
- A forum's rules strip, a locked thread's pointer and Preview (GAPS-9):
  `components/ThreadRulesStrip.tsx` (the forum's rules thread above its other threads),
  `ThreadNextControl.tsx` (moderators point a locked thread at the one that carries on; the
  "Go to …" link is in `LockedThreadNote`), `ReplyPreview.tsx` ("Preview" in `ReplyForm`) and
  `threadNumberFrom()` in `lib/forumAddresses.ts`.
- A space's moderators hide, show again and move replies (GAPS-10): `api/spacePostModeration.ts`,
  `hooks/useSpacePostModeration.ts` and `components/PostSpaceModeration.tsx` (the "Moderate"
  tools under a reply); `ForumPostCard` marks a reply hidden by its space or moved here.
- Search (S1-E8-10, FORUMS-1f): `api/forumSearch.ts`, `hooks/useForumSearch.ts`,
  `lib/forumSearchAddress.ts`, `components/ForumSearchForm.tsx`, `ForumSearchPage.tsx`
  (`/forums/search`) and `ForumSearchResultRow.tsx`.
- Staff (`/staff/forums`, owner and admin): `api/forumAdmin.ts` (`admin_list_forums()`,
  `admin_save_forum()`, `admin_delete_forum()`), `hooks/useForumAdmin.ts`, `lib/forumForm.ts`,
  and `components/staff/` (`ForumsAdminPage`, `ForumAdminRow`, `ForumForm` with
  `ForumNameFields` and `ForumPlaceFields`, `RemoveForumForm`).
- Texts: the `forums` namespace (`useForumsTranslation()`) and `forumsAdmin` for staff. Forum
  names themselves are staff content in `forum_names`, never in the locale files.

The database half is `supabase/migrations/…_forums1_a_forum_categories.sql` and
`…_forums1_b_threads_and_posts.sql`, `…_forums1_c_quotes.sql` and `…_forums1_d_read_and_unread.sql`.
- Spaces (S1-E8-06, FORUMS-2a): a space's threads live in its own hidden forum (`space-<name>`);
  `lib/spaceForums.ts` finds the space from the address, `NewThreadForm` is shared with the
  space's new-thread page, `ForumBreadcrumb` and `SpaceReplyNote` show the way through the space.
  The space screens themselves are in `src/features/spaces/`.
- Signatures (S1-E8-08, FORUMS-2d): `api/forumSignatures.ts`, `hooks/useForumSignatures.ts`,
  `lib/signatureLimits.ts`, and `components/SignatureBody.tsx` (under posts and on profiles),
  `ProfileSignatureCard.tsx`, `SignatureSettingsSection.tsx` with `SignatureWordsForm.tsx` and
  `SignaturePictureControls.tsx` (Settings), `ChangeRequestNotice.tsx` and
  `CustomisationChangeForm.tsx` (a moderator's request to change a signature or a banner).
- Ranks (S1-E8-09, FORUMS-2e): `lib/writerRanks.ts`, `api/writerRanks.ts`,
  `hooks/useWriterRank.ts`, and `components/RankChip.tsx` (on profiles and posts),
  `RankProgressBar.tsx` (drawn in the profile's ProfileLevelsBox, NEWLOOK-6). A rank is
  a text pill, never a sticker (bundle G4).
- Answered help threads (IDEAS-3f, idea IDEA-20261102-8): `api/forumAnswers.ts`,
  `hooks/useForumAnswers.ts`, the "This answered it" button in `PostActions.tsx`, the "Answer"
  pill in `ForumPostCard.tsx`, `ThreadAnswerNote.tsx` at the top of the thread and "Answered" in
  `ThreadRow.tsx`. `NewThreadForm` also takes an `initialBody`, which a chapter passage fills
  ("Discuss in the forums", built in `src/features/sharing/`).
- The simplified design for the forum pages (CALM-9b, boards simplified F02 to F05): a thread's
  row (`ThreadRow.tsx`), the search results, a post's header and the rules strip say Pinned,
  Locked, Answered, Staff, Thread starter and the post kind as bold words or in a meta line
  instead of pills; a class thread's due day is a deadline in a meta line. The new thread page
  puts the form on the page with `BeforeYouPost.tsx` beside it.
- Together's short and busy shapes (S1-E20-03): `TogetherStarters.tsx`, `NewestThreads.tsx`,
  `SmallForumGroups.tsx`, `api/forumNewest.ts` and `hooks/useNewestThreads.ts`; each forum's icon tile
  is `src/components/icons/ForumIconTile.tsx` (S1-E20-28).
