# Brief: many editions under one work

For the web builder. Written 19 December 2026 from `supabase/schema.sql`.

## The problem

Translations of one work show as separate books. The edition link exists (`stories.edition_of_story_id`), but it was made for writers who translate their own story chapter by chapter, and classics don't fit its rules.

## What the database refuses today

| Case | Result | Where |
| --- | --- | --- |
| Two editions in one language (Pope's and Chapman's English Iliad) | Refused | unique index `stories_one_edition_per_language` |
| An edition in the first edition's own language | Refused | `stories_edition_rules`, step 5 |
| An edition whose chapters don't pair one to one | Refused: each chapter must name one original chapter, each original chapter is used once, and an edition can't have more chapters | `chapters_translation_rules`, `chapters_one_translation_per_edition`, `admin_set_classic_chapters` |
| Linking a book that is already live | Refused: "An edition stays an edition of the same story" | `stories_edition_rules`, step 1 |

An edition with fewer chapters is accepted, but `edition_page_chapters` fills the gaps with the original's chapters, which is wrong for a classic.

## What is needed, for classics only

1. Several editions per language, told apart by translator (or by source edition where no translator is known). The rule for members' stories stays.
2. An edition in the first edition's language.
3. An edition with its own chapter list: `translation_of_chapter_id` may be empty, and the edition page then lists the edition's own chapters and never fills in from the original.
4. A staff-only way to link a live book to its work, keeping its address, saves, comments and reading places, with the old link still opening that edition.
5. The edition keeps its own title, blurb, content note, translator, rights, source and country limits. Check step 7 of `stories_edition_rules`, which copies the rating, category, cover and other settings from the first edition: an edition must never become more open than it was before.
6. A linked edition keeps its own address, story page and comments. Shelves, search, Discover and author pages show the work once, in the reader's language where there is one, with a language and translator picker on the work page.
7. More than 10 editions where a work needs them (`story_languages_max`).

## Tests

- Two English Iliads by different translators are editions of one work, and both open.
- A German play with 27 chapters is an edition of an English one with 6, and shows 27 chapters.
- A linked book keeps its saves and comments, and its old address opens it.
- A book limited to some countries stays limited after linking.
- A member's story still has one edition per language.

## The data

`editions-map.csv` in this folder lists each translation and its work. The classics loader can apply it once the change is in.

## Before any book is linked

1. `load-classic.sql`, `tag-classic.sql` and `load-classic-atlas.sql` look for live books with `edition_of_story_id is null`. Once books are linked, a second run would miss the editions and create duplicates. The search (`pg_temp.find_classic`, the same in all three) must first match on title, author, language and translator whether or not the book is an edition, with a check for it in `find-classic.check.sql`.
2. Linking is refused while an edition's rating or warnings are wider than the work's (hint `edition_more_open`). Line them up first.
