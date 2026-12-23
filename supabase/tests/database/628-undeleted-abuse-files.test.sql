-- Database tests for a suspected abuse image whose file is not deleted yet (S1-E10-28; Nora, SAFETY,
-- 23 Dec 2026). What it proves:
-- - picture reviewers get the list, with the case but never the file, its name or an address; members,
--   visitors and staff without the permission are refused, for the list and for the delete;
-- - another reviewer than the one who saved the record may delete the file, only after the audit log
--   says that they started, only that file and only for 10 minutes;
-- - the log says who deleted it, once, and only when the file is gone; the record stays;
-- - a picture whose decision was taken back (restored, or approved) is not listed and can't be deleted;
--   a match from the picture check without any removal is;
-- - the press says whether the account is closed now, also when the person may not close accounts.
begin;

create extension if not exists pgtap with schema extensions;

select plan(41);

-- A fresh password sign-in, as Supabase's tokens carry it in "amr": staff changes need one.
create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
                                                     'timestamp', extract(epoch from now())::bigint)))::text, true);
$$;
-- The SQLSTATE and the hint a statement raises, as "23514:hint", or null.
create function pg_temp.problem(statement text) returns text language plpgsql as $$
declare
  found_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics found_hint = pg_exception_hint;
  return sqlstate || ':' || coalesce(found_hint, '');
end;
$$;
-- A payload as server/abuse-image.ts makes it, and its signature with the test secret.
create function pg_temp.payload(picture uuid, seconds_ago integer default 0, purpose text default 'abuse_image')
returns text language sql as $$
  select jsonb_build_object('purpose', purpose, 'pictureId', picture, 'fileSha256', repeat('c', 64),
    'issuedAt', extract(epoch from now())::bigint - seconds_ago)::text;
$$;
create function pg_temp.signed(body text) returns text language sql as $$
  select encode(extensions.hmac(body, 'test-signup-secret', 'sha256'), 'hex');
$$;
create temporary table named (label text primary key, id uuid);
grant all on named to authenticated, anon;
create function pg_temp.id_of(wanted text) returns uuid language sql as $$ select id from named where label = wanted $$;
-- The record behind a picture's case, whoever asks.
create function pg_temp.record_of(wanted text) returns uuid language sql security definer as $$
  select id from public.abuse_image_evidence where case_id = (select id from named where label = 'c' || wanted);
$$;
-- Presses "Sexual image of a minor" on a picture's case, as the server does.
create function pg_temp.press(wanted text) returns jsonb language sql as $$
  select public.admin_reject_abuse_image(pg_temp.id_of('c' || wanted), 'A drawing of a child.', 'We removed it.',
    'We closed your account.', 'Clear case.', pg_temp.payload(pg_temp.id_of('p' || wanted)),
    pg_temp.signed(pg_temp.payload(pg_temp.id_of('p' || wanted))));
$$;
-- How many log lines say that a record's file delete was started, or done, and by whom.
create function pg_temp.logged(wanted text, step text) returns text language sql security definer as $$
  select count(*) || ' ' || coalesce(string_agg(right(user_id::text, 2), ','), '') from public.audit_log
  where action = 'safeguarding.abuse_file_' || step and target_id = pg_temp.record_of(wanted)::text;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

select vault.create_secret('test-signup-secret', 'signup_context_secret')
  where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
select vault.update_secret(id, 'test-signup-secret') from vault.secrets where name = 'signup_context_secret';

-- As on the live site: uploads on, no check before a picture shows.
update public.feature_flags set is_enabled = true where key = 'picture_uploads';
update public.feature_flags set is_enabled = false where key = 'picture_check';

-- Pictures 1 (adult_writer) and 2 (blocker), reported as an image of a minor, and 3 (blocked), reported
-- for another reason so that its case isn't safeguarding yet. Each has a file in Storage.
insert into public.picture_checks (user_id, bucket, path, kind)
  select ('00000000-0000-4000-8000-0000000000' || persona)::uuid, 'avatars', 'r628/' || n || '.png', 'avatar'
  from (values (1, '01'), (2, '15'), (3, '16')) as pictures (n, persona);
insert into storage.objects (bucket_id, name, owner_id)
  select bucket, path, user_id::text from public.picture_checks where path like 'r628/%';
insert into named select 'p' || substr(path, 6, 1), id from public.picture_checks where path like 'r628/%';
select pg_temp.sign_in('03');
select public.report_item('picture', id::text, (case label when 'p3' then 'hate' else 'child_sexual_content' end)::public.report_reason)
  from named where label like 'p%';
reset role;
insert into named select 'c' || substr(label, 2, 1), cases.id from named
  join public.cases on cases.item_type = 'picture' and cases.item_id = named.id where label like 'p%';

/* ---------- 1. The list ---------- */

select pg_temp.sign_in('10');
select is((select count(*)::integer from public.admin_undeleted_abuse_images()), 0, 'a picture without a record is not listed');
select is(pg_temp.press('1') ->> 'accountClosed', 'true', 'the moderator saves the first record');
-- The second one is hidden first; the press ends that quick hide and puts the removal in its place.
select public.admin_hide_abuse_image(pg_temp.id_of('c2'));
select pg_temp.press('2');
select results_eq(
  $$ select evidence_id, case_id, may_open_case from public.admin_undeleted_abuse_images(pg_temp.id_of('c1')) $$,
  $$ select pg_temp.record_of('1'), pg_temp.id_of('c1'), true $$,
  'the case page gets its own record, and safeguarding staff may open the case');
select is((select count(*)::integer from public.admin_undeleted_abuse_images()), 2, 'Today gets both');
select is((select count(*)::integer from (select to_jsonb(files)::text as line from public.admin_undeleted_abuse_images() as files) as lines
           where line ~ 'r628|avatars|00000000-0000-4000-8000'), 0, 'without the file, its name or the person');
select pg_temp.sign_in('09');
select is((select bool_or(may_open_case) from public.admin_undeleted_abuse_images()), false,
  'allowed: a reviewer without the safeguarding permission gets the list, but no way into the case');
select pg_temp.sign_in('11');
select is(pg_temp.problem($$select * from public.admin_undeleted_abuse_images()$$), '42501:not_picture_reviewer',
  'denied: staff without the picture review permission');
select is(pg_temp.problem($$select public.admin_start_abuse_file_delete(pg_temp.record_of('1'))$$), '42501:not_picture_reviewer',
  'denied: nor may they delete the file');
select is(pg_temp.problem($$select public.admin_log_abuse_file_deleted(pg_temp.record_of('1'))$$), '42501:not_picture_reviewer',
  'denied: nor write that it is deleted');
select pg_temp.sign_in('03');
select is(pg_temp.problem($$select * from public.admin_undeleted_abuse_images()$$), '42501:not_picture_reviewer', 'denied: a member');
select is(pg_temp.problem($$select public.admin_start_abuse_file_delete(pg_temp.record_of('1'))$$), '42501:not_picture_reviewer',
  'denied: a member can''t delete the file');
reset role;
select is(has_function_privilege('anon', 'public.admin_undeleted_abuse_images(uuid)', 'execute')
  or has_function_privilege('anon', 'public.admin_start_abuse_file_delete(uuid)', 'execute')
  or has_function_privilege('anon', 'public.admin_log_abuse_file_deleted(uuid)', 'execute'), false,
  'denied: a visitor can call none of them');
select is(has_function_privilege('authenticated', 'public.undeleted_abuse_images()', 'execute')
  or has_function_privilege('authenticated', 'public.started_abuse_file_delete(uuid)', 'execute'), false,
  'and nobody the internal ones, which know where the file is');

/* ---------- 2. Another reviewer deletes it ---------- */

select pg_temp.sign_in('09');
select is(public.abuse_image_file_may_go('avatars', 'r628/1.png'), false, 'another reviewer can''t reach the file before they start');
select is(public.admin_log_abuse_file_deleted(pg_temp.record_of('1')), false, 'nor say that it is deleted while it is there');
select is(public.admin_start_abuse_file_delete(pg_temp.record_of('1')), '{"bucket": "avatars", "path": "r628/1.png"}'::jsonb,
  'the start answers where the file is, for the server');
select is(pg_temp.logged('1', 'delete_started'), '1 09', 'after the log says who started');
select is(public.abuse_image_file_may_go('avatars', 'r628/1.png'), true, 'allowed: abuse_image_files_delete: now they may delete it');
select is(public.abuse_image_file_may_go('avatars', 'r628/2.png'), false, 'and no other file');
select set_config('storage.allow_delete_query', 'true', true);
delete from storage.objects where name in ('r628/1.png', 'r628/2.png');
select is(public.admin_log_abuse_file_deleted(pg_temp.record_of('1')), true, 'the file is gone');
select is(public.admin_log_abuse_file_deleted(pg_temp.record_of('1')), true, 'also when asked twice');
select is(pg_temp.logged('1', 'deleted'), '1 09', 'and the log says once who deleted it');
select results_eq($$ select evidence_id from public.admin_undeleted_abuse_images() $$, $$ select pg_temp.record_of('2') $$,
  'the line about it disappears, and the other file is still there');
select is(public.admin_start_abuse_file_delete(pg_temp.record_of('1')), null, 'trying again on a file that is gone answers nothing');
select is(public.admin_start_abuse_file_delete(pg_temp.record_of('2')) ->> 'path', 'r628/2.png', 'they start the second');
reset role;
select is((select count(*)::integer from public.abuse_image_evidence where id = pg_temp.record_of('1')), 1, 'the record stays');
select is((select count(*)::integer from public.audit_log where action like 'safeguarding.abuse_file_%'
           and to_jsonb(audit_log)::text ~ 'r628|avatars'), 0, 'and the log never names the file');
-- Ten minutes later the start no longer opens the file. The log can't be changed, so only this test,
-- as the table's owner and rolled back at the end, switches its guard off to move the time.
alter table public.audit_log disable trigger user;
update public.audit_log set created_at = now() - interval '11 minutes'
  where action = 'safeguarding.abuse_file_delete_started' and target_id = pg_temp.record_of('2')::text;
alter table public.audit_log enable trigger user;
select pg_temp.sign_in('09');
select is(public.abuse_image_file_may_go('avatars', 'r628/2.png'), false, 'ten minutes later they must start again');
select public.admin_start_abuse_file_delete(pg_temp.record_of('2'));
reset role;
delete from public.staff_permissions where user_id = '00000000-0000-4000-8000-000000000009' and permission = 'picture_review';
select pg_temp.sign_in('09');
select is(public.abuse_image_file_may_go('avatars', 'r628/2.png'), false, 'who loses the permission loses the file at once');

/* ---------- 3. Whether the account is closed ---------- */

reset role;
-- editor, with a role that decides cases but doesn't close accounts.
insert into public.staff_custom_roles (name, user_id) values ('S1-E10-28 test', '00000000-0000-4000-8000-000000000008');
insert into public.staff_custom_role_areas (custom_role_id, user_id, area, access)
  select id, user_id, 'moderation', 'act' from public.staff_custom_roles where name = 'S1-E10-28 test';
insert into public.staff_custom_role_holders (custom_role_id, user_id, granted_by_user_id)
  select id, '00000000-0000-4000-8000-000000000012', user_id from public.staff_custom_roles where name = 'S1-E10-28 test';
insert into public.staff_permissions (user_id, permission, granted_by_user_id)
  values ('00000000-0000-4000-8000-000000000012', 'picture_review', '00000000-0000-4000-8000-000000000008');
select pg_temp.sign_in('12');
select is(pg_temp.press('3'), '{"accountClosed": false, "uploaderIsStaff": false}'::jsonb,
  'someone without the right to close accounts is told that the account is still open');
reset role;
select is((public.active_sanction('00000000-0000-4000-8000-000000000016', 'ban')).id, null, 'which is true');
select is((select status::text from public.picture_checks where id = pg_temp.id_of('p3')), 'removed', 'the picture is removed all the same');

/* ---------- 4. A decision that was taken back ---------- */

-- Picture 3 was removed by editor, and moderator presses "Try again".
select pg_temp.sign_in('10');
select is((select count(*)::integer from public.admin_undeleted_abuse_images(pg_temp.id_of('c3'))), 1,
  'a picture whose removal is in force is listed');
select isnt(public.admin_start_abuse_file_delete(pg_temp.record_of('3')), null, 'a reviewer may start on it');
select is(public.abuse_image_file_may_go('avatars', 'r628/3.png'), true, 'which opens the file');
select public.admin_restore_item((select id from public.moderated_items where item_type = 'picture'
  and item_id = pg_temp.id_of('p3') and restored_at is null), 'It is a photo of a dog.');
select is((select count(*)::integer from public.admin_undeleted_abuse_images(pg_temp.id_of('c3'))), 0,
  'once staff restore the picture, it is not listed any more');
select is(public.abuse_image_file_may_go('avatars', 'r628/3.png'), false, 'an earlier start doesn''t open the file any more');
select is(public.admin_start_abuse_file_delete(pg_temp.record_of('3')), null, 'nobody can start again');
select is(public.admin_log_abuse_file_deleted(pg_temp.record_of('3')), false, 'and nobody can log a file that is still there as deleted');
reset role;

-- Picture 4 (teacher) is a match from the picture check: held, with a record but no removal.
-- With the check off an upload counts as passed, so its answer is written afterwards.
insert into public.picture_checks (user_id, bucket, path, kind)
  values ('00000000-0000-4000-8000-000000000007', 'avatars', 'r628/4.png', 'avatar');
update public.picture_checks set status = 'held' where path = 'r628/4.png';
insert into storage.objects (bucket_id, name, owner_id)
  values ('avatars', 'r628/4.png', '00000000-0000-4000-8000-000000000007');
insert into named select 'p4', id from public.picture_checks where path = 'r628/4.png';
insert into named select 'c4', public.open_picture_case(picture, true) from public.picture_checks as picture where path = 'r628/4.png';
select public.record_abuse_image_evidence(picture, cases, 'known_image_match', 'A match.', null)
  from public.picture_checks as picture, public.cases where picture.path = 'r628/4.png' and cases.id = pg_temp.id_of('c4');
select pg_temp.sign_in('10');
select is((select count(*)::integer from public.admin_undeleted_abuse_images(pg_temp.id_of('c4'))), 1,
  'a match without any removal is listed');
reset role;
-- What an appeal, or a person who looked at the match, does to the picture.
update public.picture_checks set status = 'approved' where path = 'r628/4.png';
select pg_temp.sign_in('10');
select is((select count(*)::integer from public.admin_undeleted_abuse_images(pg_temp.id_of('c4'))), 0,
  'once the picture is approved, it is not listed any more');
reset role;

select * from finish();
rollback;
