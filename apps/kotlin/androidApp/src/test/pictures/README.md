# Pictures of every app screen (APPS-SHOTS-1)

`ScreenPicturesTest` opens every screen of the Android app and saves a picture of it: phone, small
phone and tablet, day and night, English and Romanian, and with very large text. It needs no phone
and no internet. The iPhone app draws the same shared screens, but its frame and tab bar are not in
these pictures.

## Look at the pictures

From `apps/kotlin/`:

```
./gradlew :androidApp:testDebugUnitTest --tests '*ScreenPicturesTest*'
```

They are in `androidApp/build/screen-pictures/`. On a pull request, download `app-screen-pictures`
from the "Android app and shared rules" run.

The test fails when a screen crashes, or when it asks the database something that has no recorded
answer. It doesn't compare pictures: a person looks at them.

## Where the answers come from

- `sample-stories.sql`: invented stories, chapters and one shelf, for a local database only.
- `answers/visitor.json` and `answers/teacher.json`: what the local database answered to a visitor
  and to the seed persona `teacher`. `blocker.json` (no story yet) and `kid_14_waiting.json` (waits for
  a parent) are for the Write tab. Everything in them is invented. `answers/newcomer.json` is written
  by hand: a member on the day of joining, whom the seed doesn’t have. So is
  `answers/story-pages.json`: stories with 15 chapters, two languages, poems and a question in front.
  `answers/reader-pages.json`: recipes and guides with photos, the ends of a chapter, a translation, a classic and a historical document.
- `photos/`: the pictures in the sample chapters. They are drawn by a script, not taken by anybody.
- `StepsBeforeWriting.kt` needs no file: it is the newcomer with another answer to one question,
  for the age check and a parent’s yes.
- `EditorWalk.kt` needs no file: it has one chapter of its own, because it saves.

## Record the answers again

Do this when a screen asks a new question or a database function changes its answer.

1. Start the local database: `npx supabase start`, then `npx supabase db reset`.
2. Load the sample stories (never into a hosted database):
   `docker exec -i supabase_db_webapp psql -U postgres < apps/kotlin/androidApp/src/test/pictures/sample-stories.sql`
3. Run the test with two settings: `RECORD_WITH_LOCAL_KEY`, the publishable key that
   `npx supabase status` prints, and `RECORD_WITH_PASSWORD`, the seed personas' password from
   `supabase/README.md`. The recorder talks only to `127.0.0.1`, so it can't read the live site.
4. Commit the changed files in `answers/`.

To add a screen, add a `Shot` to `ScreenPicturesTest.kt` and record.
