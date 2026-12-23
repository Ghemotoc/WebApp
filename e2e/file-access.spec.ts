/**
 * End-to-end tests for which files the real Storage opens (STORAGE-1; CLAUDE.md rules 1 and 18).
 *
 * Who runs it: `npm run test:e2e`, against the local Supabase. The rules themselves are in pgTAP
 * tests 595 and 244, where the test says what Storage is doing; here Storage says it itself, so a
 * Storage version that names its calls another way fails this spec.
 * What it proves:
 * - a visitor signs the address of a published story's cover and not of a draft's, and a folder
 *   listing holds neither;
 * - the writer still opens and lists their own covers;
 * - a copy sent to a parent opens with the link's token, for a visitor, and not without it.
 * Test data: made here with fixed ids and removed afterwards; no browser page is needed.
 */
import { expect, test } from './support/test';
import { runSql } from './support/database';
import { makeTestClient, signInPersona } from './support/personas';

const writerId = '00000000-0000-4000-8000-000000000001';
const kidId = '00000000-0000-4000-8000-000000000003';
const supportId = '00000000-0000-4000-8000-000000000011';
const publishedStoryId = '00000000-0000-4000-9e00-000000000f00';
const draftStoryId = '00000000-0000-4000-9e00-000000000f01';
const requestId = '00000000-0000-4000-9e00-000000000f02';
/** The covers sit in one folder, so a listing of it would show both. */
const folder = 'e2e-file-access';
const publishedCover = `${folder}/published.webp`;
const draftCover = `${folder}/draft.webp`;
const copyFile = '0d0d0d0d-0000-4000-8000-0000000000f3.zip';
const parentToken = 'e2e-file-access-parent-token-abcdefghijk';

/** Removes this spec's rows. */
function cleanUp() {
  runSql(`
    select set_config('storage.allow_delete_query', 'true', false);
    delete from storage.objects where name like '${folder}/%' or name = '${copyFile}';
    delete from public.picture_checks where path like '${folder}/%';
    delete from public.exports where file_name = '${copyFile}';
    delete from public.data_requests where id = '${requestId}';
    delete from public.stories where id in ('${publishedStoryId}', '${draftStoryId}');`);
}

/** Makes a published story and a draft one, a cover for each and a copy a parent has opened. */
function insertFiles() {
  runSql(`
    insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, visibility)
      select made.id::uuid, '${writerId}', made.slug, 'E2E file access', 'en',
        (select id from public.categories where slug = 'fiction'), 'all_ages', 'public'
      from (values ('${publishedStoryId}', 'e2e-file-access-1'), ('${draftStoryId}', 'e2e-file-access-2'))
        as made (id, slug);
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
        status, published_title, published_body, published_word_count, first_published_at)
      values ('${publishedStoryId}', '${writerId}', 'e2efile1', 1, 'One', 'Text', 1, 'published', 'One', 'Text',
        1, now());
    insert into public.picture_checks (user_id, bucket, path, kind, story_id, status) values
      ('${writerId}', 'covers', '${publishedCover}', 'cover', '${publishedStoryId}', 'passed'),
      ('${writerId}', 'covers', '${draftCover}', 'cover', '${draftStoryId}', 'passed');
    insert into public.data_requests (id, user_id, request_type, channel, received_on, due_on,
        identity, identity_asked_at, note, created_by_user_id, handled_by_user_id, goes_to_parent,
        parent_copy_token_hash, parent_copy_sent_at, parent_copy_opened_at)
      values ('${requestId}', '${kidId}', 'copy', 'email', current_date,
        (current_date + interval '1 month')::date, 'confirmed', now(), 'e2e file access',
        '${supportId}', '${supportId}', true,
        encode(extensions.digest('${parentToken}', 'sha256'), 'hex'), now(), now());
    insert into public.exports (user_id, kind, data_request_id, display_name, file_name, state,
        file_size, ready_at, expires_at)
      values ('${kidId}', 'data_request', '${requestId}', 'D-000098-copy.zip', '${copyFile}',
        'ready', 10, now(), now() + interval '7 days');
    insert into storage.objects (bucket_id, name, owner_id, metadata) values
      ('covers', '${publishedCover}', '${writerId}', '{"size": 10}'),
      ('covers', '${draftCover}', '${writerId}', '{"size": 10}'),
      ('exports', '${copyFile}', '${supportId}', '{"size": 10}');`);
}

test.describe('which files Storage opens (STORAGE-1)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    insertFiles();
  });
  test.afterAll(cleanUp);

  test('a visitor opens a published story’s cover, not a draft’s, and lists neither', async () => {
    const covers = makeTestClient().storage.from('covers');
    expect((await covers.createSignedUrl(publishedCover, 60)).error).toBeNull();
    expect((await covers.createSignedUrl(draftCover, 60)).error).not.toBeNull();
    expect((await covers.list(folder)).data ?? []).toEqual([]);
  });

  test('the writer opens and lists their own covers', async () => {
    const writer = await signInPersona('adult_writer');
    const covers = writer.client.storage.from('covers');
    expect((await covers.createSignedUrl(draftCover, 60)).error).toBeNull();
    const names = ((await covers.list(folder)).data ?? []).map((file) => file.name);
    expect(names.sort()).toEqual(['draft.webp', 'published.webp']);
  });

  test('a parent’s copy opens with the link’s token and not without it', async ({ request }) => {
    // Step 1: the public client alone, as any visitor could use it.
    const exports = makeTestClient().storage.from('exports');
    expect((await exports.createSignedUrl(copyFile, 60)).error).not.toBeNull();
    // Step 2: through our server, with a wrong token and with the link's own.
    const askFor = (token: string) =>
      request.post('/api/data-request-parent/file', { data: { token, fileName: copyFile } });
    expect((await askFor('another-token')).status()).toBe(404);
    const opened = await askFor(parentToken);
    expect(opened.status()).toBe(200);
    expect((await opened.json()).address).toContain(`/object/sign/exports/${copyFile}`);
  });
});
