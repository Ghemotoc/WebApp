# tags

Tags as one idea with a name in each language, the recommended tags, and the staff queue where
the moderation team approves, renames or rejects the tags writers add (CMS-1e; Robert's tag task,
30 Oct 2026) and links each tag to a genre and a mood (TAGLINKS-1), and the rank badges a story's cover shows for its tags (CMS-1g). The tag box itself stays in `src/features/writing/components/TagInput.tsx`.

- `lib/tagCatalogue.ts`: shows a tag in the interface language and recognises a name typed in
  another language ("fantezie" is Fantasy in English), with the same rule as the database's
  `normalise_tag()`.
- `api/tagStore.ts`: the approved tags with their names (anyone), and `admin_list_tags()`,
  `admin_name_tag()` and `admin_reject_tag()` for staff.
- `hooks/useTagCatalogue.ts` (every screen that shows tags) and `hooks/useTagQueue.ts` (staff).
- Rank badges (CMS-1g): `api/tagRanks.ts` (`story_tag_ranks()`, `set_rank_badge_tags()`),
  `hooks/useTagRanks.ts`, `lib/rankPick.ts` (at most 3 picks), `components/RankBadges.tsx` (the rank
  line in the story page's hero, as links) and `components/RankBadgePicker.tsx` (Story settings).
- Names in every language (S1-E18-16): `api/namesToWrite.ts` (`admin_names_to_write()`,
  `admin_save_names()`), `hooks/useNamesToWrite.ts`, `lib/namesListCsv.ts` (the list a translator
  fills in) and `components/staff/NamesByLanguage.tsx` (/staff/tags/languages) with `NamesForm.tsx`
  and `NamesListFiles.tsx`. The words of tags, genres and moods in a language come from
  `src/lib/namesByLanguage.ts`.
- `components/staff/`: `TagsAdminPage.tsx` (/staff/tags and /staff/tags/missing),
  `TagDecisionRow.tsx` (a name per language, Approve or Save the names, Reject) and
  `RejectTagForm.tsx`.

- Joined tags (S1-E18-39): no code here. The database's `join_tags()` makes two tags one, and an old name or
  address leads to the tag that stayed (`joined_tags`).

The database half is `supabase/migrations/…_cms_1e_tags.sql`: a new name makes a waiting tag that
only its writer sees; readers, story pages and tag pages see approved tags only.
