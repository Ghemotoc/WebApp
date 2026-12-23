-- STORAGE-1: tighten storage read rules (BUILD ORDER, 22 Dec 2026; CLAUDE.md rules 1, 6 and 18).
--
-- A file in Storage now opens for exactly the people who can open the page it belongs to:
-- 1. storage_reads_one_file(): the public read rules answer for one named file (reading it or
--    signing its address) and not for any other Storage call;
-- 2. picture_is_visible(): a cover follows its story, a chapter picture follows the published
--    chapters that show it, and a space's banner, logo or crest follows the space;
-- 3. export_parent_link_open_allowed(): the copy sent to a parent opens with the link's own token,
--    which server/data-request-parent/copy-file.ts passes on.
-- Unchanged: the rules for the uploader and for moderation staff (picture_reader_may_see()), for
-- the owner of a copy, and every rule about adding or deleting files.
-- Who calls these: only Storage's read rules below, and picture_state_json() for the pictures a
-- page names. Test: supabase/tests/database/595-storage-read-rules.test.sql.
-- Undo: run the three function bodies and nine policies again from 20270130100002 (function 2),
-- 20261217100001 (function 3 and its policy), 20261031100003, 20261103100001, 20261104180002,
-- 20261203100002, 20261204100002, 20270102100002, 20270110100002 and 20270128100002 (policies).

/* ---------- 1. One file at a time ---------- */

/**
 * storage_reads_one_file: is this Storage call about reading one named file?
 * Inputs: none; Storage names its own call in the setting storage.operation
 *   ("storage.object.sign"; some versions leave out "storage.").
 * Returns: true for reading a file, reading its details and signing its address; false for
 *   anything else, and outside Storage.
 * Raises: nothing.
 * Where it fits: every "anyone may see it" read rule on storage.objects. Own function rather than
 *   storage.allow_any_operation(), which not every version of Storage has.
 */
create function public.storage_reads_one_file()
returns boolean
language sql
stable
set search_path = ''
as $$
  select regexp_replace(coalesce(current_setting('storage.operation', true), ''), '^storage\.', '')
    in ('object.get_authenticated', 'object.get_authenticated_info', 'object.sign');
$$;
comment on function public.storage_reads_one_file() is
  'True while Storage reads or signs one named file; the public read rules need it (STORAGE-1).';
revoke all on function public.storage_reads_one_file() from public;
grant execute on function public.storage_reads_one_file() to anon, authenticated;

/* ---------- 2. Pictures follow the page they are on ---------- */

/**
 * story_cover_may_show: may the caller see the cover of this story?
 * Input: target_story_id, the story (null for a cover without one).
 * Returns: true for anyone who can read the story (plan_story_readable(): a published chapter, its
 *   visibility, class, rating, blocks and moderation) and for staff who may open stories.
 * Raises: nothing. Internal: picture_is_visible(). The writer has their own rule.
 */
create function public.story_cover_may_show(target_story_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select target_story_id is not null
    and (public.plan_story_readable(target_story_id) or public.staff_may('stories', 'view'));
$$;
comment on function public.story_cover_may_show(uuid) is
  'Internal: true when the caller can read the story a cover belongs to, or is staff for stories (STORAGE-1).';
revoke all on function public.story_cover_may_show(uuid) from public, anon, authenticated;

/**
 * chapter_shows_picture: can the caller read this chapter, and does it show this picture?
 * Input: target_chapter_id, the chapter; target_picture_id, the picture.
 * Returns: true when the chapter is published, its published text has the picture and the caller
 *   can read it (chapter_is_readable(), the story's rating, blocks).
 * Raises: nothing. Internal: chapter_picture_may_show().
 */
create function public.chapter_shows_picture(target_chapter_id uuid, target_picture_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.chapters
    join public.stories on stories.id = chapters.story_id
    where chapters.id = target_chapter_id
      and chapters.status = 'published'
      -- The text names a picture as "picture:<ID>" (chapter_picture_references()).
      and position('picture:' || target_picture_id::text in chapters.published_body) > 0
      and public.chapter_is_readable(chapters.id)
      and public.rating_allows(stories.rating)
      and not public.is_blocked_with(stories.user_id));
$$;
comment on function public.chapter_shows_picture(uuid, uuid) is
  'Internal: true when the caller can read this published chapter and it shows the picture (STORAGE-1).';
revoke all on function public.chapter_shows_picture(uuid, uuid) from public, anon, authenticated;

/**
 * chapter_picture_may_show: may the caller see this picture from a chapter?
 * Input: picture, the picture_checks row.
 * Returns: true when a published chapter by the same writer that the caller can read has the
 *   picture in its published text (a writer may use one picture in several chapters), and for
 *   moderation staff.
 * Raises: nothing. Internal: picture_is_visible().
 */
create function public.chapter_picture_may_show(picture public.picture_checks)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.staff_may('moderation', 'view')
    -- The chapter it was uploaded in comes first: nearly every picture is there, so the writer's
    -- other chapters are rarely searched.
    or public.chapter_shows_picture(picture.chapter_id, picture.id)
    or exists (
      select 1 from public.chapters
      where chapters.user_id = picture.user_id
        and chapters.status = 'published'
        and chapters.id is distinct from picture.chapter_id
        and public.chapter_shows_picture(chapters.id, picture.id));
$$;
comment on function public.chapter_picture_may_show(public.picture_checks) is
  'Internal: true when a published chapter the caller can read shows the picture, or for moderation staff (STORAGE-1).';
revoke all on function public.chapter_picture_may_show(public.picture_checks) from public, anon, authenticated;

/**
 * space_picture_may_show: may the caller see this picture from a space?
 * Input: target_picture_id, the picture.
 * Returns: true when a space uses it as its banner, logo or certificate crest and the caller sees
 *   that space's card (space_card_visible()), or when it is the crest on a certificate the caller
 *   got or signed.
 * Raises: nothing. Internal: picture_is_visible().
 */
create function public.space_picture_may_show(target_picture_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
      select 1 from public.spaces
      where target_picture_id in (spaces.banner_picture_id, spaces.logo_picture_id, spaces.crest_picture_id)
        and public.space_card_visible(spaces))
    or exists (
      select 1 from public.certificates
      where certificates.crest_picture_id = target_picture_id
        and (select auth.uid()) in (certificates.user_id, certificates.teacher_user_id));
$$;
comment on function public.space_picture_may_show(uuid) is
  'Internal: true when the caller sees the space or holds the certificate that shows the picture (STORAGE-1).';
revoke all on function public.space_picture_may_show(uuid) from public, anon, authenticated;

/**
 * picture_page_may_show: may the caller open the page this picture belongs to?
 * Input: picture, the picture_checks row.
 * Returns: true or false from the function for its bucket; true for pictures that belong to no
 *   page of their own (profile pictures, signatures, landing pages, sponsors and brand files).
 *   A Story Atlas picture also has its own rule, atlas_picture_is_public().
 * Raises: nothing. Internal: picture_is_visible().
 */
create function public.picture_page_may_show(picture public.picture_checks)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case picture.bucket
    when 'covers' then public.story_cover_may_show(picture.story_id)
    when 'chapter-images' then public.chapter_picture_may_show(picture)
    when 'space-banners' then public.space_picture_may_show(picture.id)
    else picture.story_id is null or public.story_cover_may_show(picture.story_id)
  end;
$$;
comment on function public.picture_page_may_show(public.picture_checks) is
  'Internal: true when the caller may open the story, chapter or space the picture belongs to (STORAGE-1).';
revoke all on function public.picture_page_may_show(public.picture_checks) from public, anon, authenticated;

/**
 * picture_is_visible: may anyone who is not the uploader or a picture reviewer see this picture?
 * Inputs: bucket and path of the Storage object.
 * Returns: true when the picture passed its check (or a person approved it), is not deleted or
 *   moderated away, is not a cover staff hid, and the caller may open the page it belongs to
 *   (STORAGE-1; before, a story's picture followed only the story's rating and blocks, QA-1b).
 * Raises: nothing.
 * Where it fits: the "_select_visible" Storage rules and picture_state_json(); the uploader and
 *   staff are let in separately by picture_reader_may_see().
 */
create or replace function public.picture_is_visible(bucket text, path text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    -- Step 1: the picture passed its check and nobody took it down.
    select 1 from public.picture_checks
    where picture_checks.bucket = picture_is_visible.bucket and picture_checks.path = picture_is_visible.path
      and picture_checks.status in ('passed', 'approved')
      and picture_checks.deleted_at is null
      and not public.is_moderated_away('picture', picture_checks.id)
      -- Step 2: the caller may open the story, chapter or space it is on.
      and public.picture_page_may_show(picture_checks))
    -- Step 3: a cover staff hid shows the automatic cover instead (ADMIN2-b3).
    and not exists (
      select 1 from public.stories
      where picture_is_visible.bucket = 'covers'
        and picture_is_visible.path in (stories.cover_tall_path, stories.cover_square_path)
        and stories.cover_hidden_at is not null);
$$;
comment on function public.picture_is_visible(text, text) is
  'True when a picture passed its check or was approved, isn''t deleted or hidden, and the caller may open the page it is on (S1-E10-05, STORAGE-1).';

/* ---------- The public read rules, for one file at a time ---------- */

/**
 * Policy pictures_select_visible: anyone reads a cover or profile picture they may see
 * (S1-E10-05 criterion 2), one named file at a time (STORAGE-1).
 */
drop policy pictures_select_visible on storage.objects;
create policy pictures_select_visible
  on storage.objects for select to anon, authenticated
  using (bucket_id in ('covers', 'avatars') and public.storage_reads_one_file()
    and public.picture_is_visible(bucket_id, name));
comment on policy pictures_select_visible on storage.objects is
  'Allows anyone to read one cover or profile picture that is visible to them (S1-E10-05, STORAGE-1).';

/** Policy chapter_images_select_visible: anyone reads a picture from a chapter they can read (S1-E3-09). */
drop policy chapter_images_select_visible on storage.objects;
create policy chapter_images_select_visible
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'chapter-images' and public.storage_reads_one_file()
    and public.picture_is_visible(bucket_id, name));
comment on policy chapter_images_select_visible on storage.objects is
  'Allows anyone to read one picture from a published chapter they can read (S1-E3-09, STORAGE-1).';

/** Policy atlas_images_select_public: anyone reads a picture from a public Story Atlas (S1-E17-32). */
drop policy atlas_images_select_public on storage.objects;
create policy atlas_images_select_public
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'atlas-images' and public.storage_reads_one_file()
    and public.atlas_picture_is_public(name));
comment on policy atlas_images_select_public on storage.objects is
  'Allows anyone to read one picture of a character shown in a public Story Atlas (S1-E17-32, STORAGE-1).';

/** Policy space_banners_select_visible: whoever sees a space reads its pictures (FORUMS-2c). */
drop policy space_banners_select_visible on storage.objects;
create policy space_banners_select_visible
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'space-banners' and public.storage_reads_one_file()
    and public.picture_is_visible(bucket_id, name));
comment on policy space_banners_select_visible on storage.objects is
  'Allows whoever sees a space or holds its certificate to read one of its pictures (FORUMS-2c, STORAGE-1).';

/** Policy signature_pictures_select_visible: anyone reads a forum signature's picture (S1-E8-08). */
drop policy signature_pictures_select_visible on storage.objects;
create policy signature_pictures_select_visible
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'signature-pictures' and public.storage_reads_one_file()
    and public.picture_is_visible(bucket_id, name));
comment on policy signature_pictures_select_visible on storage.objects is
  'Allows anyone to read one signature picture that passed its check (S1-E8-08, STORAGE-1).';

/** Policy landing_pictures_select_visible: anyone reads a landing page's picture (CONTESTS-13a2a). */
drop policy landing_pictures_select_visible on storage.objects;
create policy landing_pictures_select_visible
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'landing-pictures' and public.storage_reads_one_file()
    and public.picture_is_visible(bucket_id, name));
comment on policy landing_pictures_select_visible on storage.objects is
  'Allows anyone to read one landing page picture that passed its check (CONTESTS-13a2a, STORAGE-1).';

/** Policy sponsor_creatives_select_visible: anyone reads a sponsor's picture (S1-E12-02). */
drop policy sponsor_creatives_select_visible on storage.objects;
create policy sponsor_creatives_select_visible
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'sponsor-creatives' and public.storage_reads_one_file()
    and public.picture_is_visible(bucket_id, name));
comment on policy sponsor_creatives_select_visible on storage.objects is
  'Allows anyone to read one sponsor picture that passed its check (S1-E12-02, STORAGE-1).';

/** Policy brand_assets_select_visible: anyone reads a brand logo or emblem (BRAND-1a). */
drop policy brand_assets_select_visible on storage.objects;
create policy brand_assets_select_visible
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'brand-assets' and public.storage_reads_one_file()
    and public.picture_is_visible(bucket_id, name));
comment on policy brand_assets_select_visible on storage.objects is
  'Allows anyone to read one brand file that passed its check (BRAND-1a, STORAGE-1).';

/* ---------- 3. The copy sent to a parent ---------- */

/**
 * export_parent_link_open_allowed: does this request carry the link that opens this copy?
 * Input: object_name, the file's random name in the exports bucket.
 * Returns: true while the copy is ready and its link was opened less than an hour ago, and only
 *   when the request's x-parent-copy-token header holds that link's own token (STORAGE-1). The
 *   database keeps the token's hash, never the token.
 * Raises: nothing.
 * Where it fits: policy exports_select_parent_link; server/data-request-parent/copy-file.ts sends
 *   the header after the parent opened the link (open_data_request_parent_copy()).
 */
create or replace function public.export_parent_link_open_allowed(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.exports
    join public.data_requests on data_requests.id = exports.data_request_id
    where exports.file_name = object_name
      and exports.kind = 'data_request'
      and exports.state = 'ready'
      and exports.expires_at > now()
      and data_requests.goes_to_parent
      and data_requests.parent_copy_opened_at > now() - interval '1 hour'
      and data_requests.parent_copy_token_hash = encode(extensions.digest(
        nullif(current_setting('request.headers', true), '')::jsonb ->> 'x-parent-copy-token', 'sha256'), 'hex'));
$$;
comment on function public.export_parent_link_open_allowed(text) is
  'True when the request carries the token of the parent''s link that opens this copy (S1-E11-09, STORAGE-1).';

/**
 * Policy exports_select_parent_link: a parent's copy opens with the link's own token, signed out,
 * for one named file (S1-E11-09: "a one-time link to the checked email address").
 */
drop policy exports_select_parent_link on storage.objects;
create policy exports_select_parent_link
  on storage.objects for select to anon
  using (bucket_id = 'exports' and public.storage_reads_one_file()
    and public.export_parent_link_open_allowed(name));
comment on policy exports_select_parent_link on storage.objects is
  'Allows a parent to read the copy their link opens, within the link''s hour and with its token (S1-E11-09, STORAGE-1).';
