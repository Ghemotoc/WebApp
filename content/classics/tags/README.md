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
The period tag comes from the year of first publication: "ancient world" before 500,
"middle ages" 500 to 1499, then the century ("16th century" to "20th century").
Works with no known year get no period tag.

Add a new tag here before any pack uses it; the loader refuses a tag that isn't listed.
