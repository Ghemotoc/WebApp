/**
 * cookbook: a small Non-fiction book with a recipe and a how-to guide, for the cookbook checks
 * (COOK-QA).
 *
 * What it makes, before the spec and removed after it:
 * - two throwaway adult members, a writer and a reader, so no seed persona's language or stories
 *   change under another spec (the same reason e2e/support/testAccounts.ts exists);
 * - one published story by that writer in Non-fiction, in the Cookery and Crafts and making
 *   genres, with two published chapters (a recipe, a how-to with sharp tools) whose titles,
 *   ingredients, notes and steps hold words as long as a real writer might type;
 * - two empty draft chapters, one to become a recipe in the editor and one a how-to.
 * Who uses it: e2e/cookbooks.spec.ts.
 * What it calls: runSql() for the rows and ensureTestMember() for the accounts. Test data only:
 * @example.com addresses and words made up here (CLAUDE.md, Safety while building).
 */
import { runSql } from './database';
import { ensureTestMember } from './longContent';

/** The two throwaway members' addresses: synthetic, local only. */
export const cookbookWriterEmail = 'cookbook-writer-e2e@example.com';
export const cookbookReaderEmail = 'cookbook-reader-e2e@example.com';

/** The story and its chapters (chapters_code_shape: eight letters or digits). */
export const cookbookSlug = 'cookbook-e2e-september-kitchen';
export const cookbookTitle = 'The September kitchen';
export const recipeCode = 'cookrcp1';
export const howToCode = 'cookhow1';
export const recipeDraftCode = 'cookdrf1';
export const howToDraftCode = 'cookdrf2';

/** The published recipe: serves 4, 45 minutes in all, one step with a 15-minute timer. */
const recipeFields = {
  serves: { amount: 4, unit: 'people' },
  prep_minutes: 30,
  cook_minutes: 15,
  ingredients: [
    { heading: 'For the dough' },
    { quantity: 500, unit: 'g', item: 'potatoes', note: 'floury ones, boiled the day before' },
    { quantity: 1.5, unit: 'tbsp', item: 'semolina' },
    { heading: 'For the filling' },
    { quantity: 12, item: 'plums' },
    { item: 'Lebensmittelfarbenverpackungsetiketten and hand-stretched wholewheat breadcrumbs' },
  ],
  steps: [
    { text: 'Mash the potatoes and knead them with the semolina until the dough stops sticking.' },
    { text: 'Fold a piece of dough round each plum.' },
    { text: 'Simmer the dumplings until they float.', timer_minutes: 15 },
  ],
  tips: ['Wet hands keep the dough from sticking.'],
  story_behind: 'My grandmother made these every September.',
  allergens: ['gluten'],
  diet: ['vegetarian'],
};

/** The published guide: hard, two and a half hours, with safety notes. */
const howToFields = {
  difficulty: 'advanced',
  total_minutes: 150,
  makes: '1 stool, 45 cm',
  risky_work: true,
  safety_notes: 'Wear eye protection and keep both hands behind the blade.',
  materials: [
    { quantity: 4, item: 'legs', note: 'ash or beech' },
    { quantity: 1, unit: 'sheet', item: 'plywood' },
  ],
  tools: ['Hand saw', 'Drill with a 12 mm bit'],
  steps: [
    { text: 'Cut the four legs to the same length.', check: 'they stand level on a flat table.' },
    { text: 'Drill the seat and glue the legs in.' },
  ],
  story_behind: 'The first one I made still holds the kitchen door open.',
};

/**
 * The SQL ID of a member with this address.
 *
 * @param email - one of the two addresses above
 * @returns a subselect for the statements below
 */
function memberIdSql(email: string): string {
  return `(select id from auth.users where email = '${email}')`;
}

/** The chapters' codes as a SQL list. */
const codesSql = [recipeCode, howToCode, recipeDraftCode, howToDraftCode]
  .map((code) => `'${code}'`)
  .join(', ');

/** SQL on picture_checks: the pictures added to the book's chapters. */
export const cookbookPicturesSql = `chapter_id in
  (select id from public.chapters where code in (${codesSql}))`;

/** The statements that take the book's pictures away, with their checks, cases and notices. */
const removePicturesSql = `
    delete from public.notifications where case_id in
      (select case_id from public.picture_checks where ${cookbookPicturesSql});
    delete from public.case_actions where case_id in
      (select case_id from public.picture_checks where ${cookbookPicturesSql});
    with removed as
      (delete from public.picture_checks where ${cookbookPicturesSql} returning case_id)
    delete from public.cases where id in (select case_id from removed);
    delete from public.rate_limit_events where user_id = ${memberIdSql(cookbookWriterEmail)};
    -- Publishing queues a job for its chapter; left behind it would break the next spec that
    -- runs the queue (QA-3).
    delete from public.jobs where payload ->> 'chapter_id' in
      (select id::text from public.chapters where code in (${codesSql}));`;

/**
 * Lets the local server store picture check results, or takes that away again.
 *
 * The local server signs its results with PICTURE_CHECK_SECRET (playwright.config.ts) and the
 * database checks them against the same made-up value in its Vault: never a real secret.
 *
 * @param state - 'on' before the spec, 'off' after it, as e2e/chapter-pictures.spec.ts leaves it
 */
export function switchPictureUploads(state: 'on' | 'off'): void {
  runSql(`update public.feature_flags set is_enabled = ${String(state === 'on')}
      where key = 'picture_uploads';
    delete from vault.secrets where name = 'picture_check_secret';`);
  if (state === 'off') return;
  runSql(`select vault.create_secret('local-e2e-picture-secret', 'picture_check_secret');`);
}

/** Removes the book and what hangs off it; the two accounts stay for the next run. */
export function removeCookbook(): void {
  runSql(`${removePicturesSql}
    delete from public.library_entries
      where user_id = ${memberIdSql(cookbookReaderEmail)};
    delete from public.chapters where code in (${codesSql});
    delete from public.stories where slug = '${cookbookSlug}';`);
}

/** The insert for one published, laid-out chapter. */
function publishedChapterSql(chapter: {
  code: string;
  position: number;
  title: string;
  layout: 'recipe' | 'how_to';
  fields: object;
}): string {
  const { code, position, title, layout, fields } = chapter;
  const fieldsSql = `'${JSON.stringify(fields).replaceAll("'", "''")}'::jsonb`;
  return `insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count,
      first_published_at, layout, draft_layout_fields, published_layout_fields)
    select id, user_id, '${code}', ${String(position)}, '${title}', 'Words of the chapter.', 40,
      'published', '${title}', 'Words of the chapter.', 40, now(), '${layout}',
      public.clean_layout_fields('${layout}', ${fieldsSql}),
      public.clean_layout_fields('${layout}', ${fieldsSql})
    from public.stories where slug = '${cookbookSlug}';`;
}

/** The insert for one empty draft in prose, as the editor's "New chapter" makes it. */
function draftChapterSql(code: string, position: number, title: string): string {
  return `insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status)
    select id, user_id, '${code}', ${String(position)}, '${title}', '', 0, 'draft'
    from public.stories where slug = '${cookbookSlug}';`;
}

/** Puts the two members and the book in the database, after removing any left from before. */
export function seedCookbook(): void {
  // Step 1: the people.
  ensureTestMember(cookbookWriterEmail, 'cookbookwritere2e');
  ensureTestMember(cookbookReaderEmail, 'cookbookreadere2e');
  removeCookbook();
  // Step 2: the book, for all ages, in Non-fiction (the only category with the two layouts).
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      genre_slugs, completion_status, rating, first_published_at, last_chapter_published_at)
    values (${memberIdSql(cookbookWriterEmail)}, '${cookbookSlug}', '${cookbookTitle}',
      'Dumplings, a stool to eat them on and the stories behind both.', 'en',
      (select id from public.categories where slug = 'nonfiction_essays'),
      array['cookery', 'crafts_and_making'], 'ongoing', 'all_ages', now(), now());`);
  // Step 3: the published pages and the two empty drafts.
  runSql(
    publishedChapterSql({
      code: recipeCode,
      position: 1,
      title: 'Plum dumplings',
      layout: 'recipe',
      fields: recipeFields,
    }) +
      publishedChapterSql({
        code: howToCode,
        position: 2,
        title: 'A three-legged kitchen stool',
        layout: 'how_to',
        fields: howToFields,
      }) +
      draftChapterSql(recipeDraftCode, 3, 'Pancakes') +
      draftChapterSql(howToDraftCode, 4, 'Sharpening a knife'),
  );
}

/**
 * Sets a member's saved language, which wins over the browser's on every device (S1-E1-04).
 *
 * @param email - one of the two addresses above
 * @param language - 'ro' or 'en'
 */
export function setCookbookMemberLanguage(email: string, language: 'ro' | 'en'): void {
  runSql(`update public.profiles set locale = '${language}' where id = ${memberIdSql(email)};`);
}
