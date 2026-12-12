# Classics tags (CLASSICS-TAGS)

Every classic carries up to three genres and a handful of English tags, so readers can
find classics by genre and theme in every language (Robert, 12 Dec 2026).

## Pack fields

A work in a classics pack (`content/classics/bulk-*/works-*.jsonl.gz`, or any pack the
"Load classics" workflow reads) may carry two optional fields:

| Field | Type | Rule |
| --- | --- | --- |
| `genres` | array of genre slugs | 1 to 3 slugs from `public.genres` (seeded in `supabase/migrations/20270205100814_s1_e3_01_genres.sql`); an 18+ genre (`erotic_romance`, `erotica`, `erotic_poetry`) only on an 18+ work. Stored in `stories.genre_slugs`. |
| `tags` | array of tag names | 1 to 6 names from `vocabulary.txt`, written exactly as there (lower case, spaces). At most 5 themes plus 1 period tag. Stored as approved rows in `tags` and linked through `story_tags`. |

Example:

```json
{"id": "en-hamlet", "genres": ["plays"], "tags": ["revenge", "family", "madness", "death", "17th century"]}
```

## Vocabulary

`vocabulary.txt` holds one tag per line: the theme tags first, then the period tags.
Tags are in English for every language, because tags have no translations yet.
The period tag comes from the earlier of the year of first publication and the year the author
died, so a work printed long after its author's death, or a translation dated by its translator,
is placed in the author's time: "ancient world" before 500, "middle ages" 500 to 1499, then the
century ("16th century" to "20th century"). Works with neither year get no period tag.

Add a new tag here before any pack uses it; the loader refuses a tag that isn't listed.

## The tag list and how it reaches the platform

`classic-tags.jsonl` holds the genres and tags for every live classic, one work per line:
`{"id", "author", "title", "genres", "tags"}`. The author and title are how the loader finds the
work on the platform, the same way the texts loader does. Each line was chosen by reading the
work's blurb, kind and form (12 Dec 2026); `scripts/classics/classic-tags.test.ts` checks every
line against the rules above.

To load it: Actions › "Load classics" › Run workflow, mode **tags**, confirm `LOAD`. The workflow
runs `scripts/classics/build-tags-sql.py`, which checks the list again and writes SQL parts that
call `pg_temp.tag_classic` (`scripts/classics/tag-classic.sql`) once per work. That function sets
`stories.genre_slugs`, adds each tag to `tags` as approved (by the owner account), makes the
work's `story_tags` exactly the listed ones and writes one audit row per changed work. It never
reads or writes chapter text. Running it twice changes nothing the second time; a work that isn't
on the platform is skipped.
