-- Database tests for the copy of the data that goes out with a ban notice (S1-E13-10; Laura, LEGAL,
-- and Vera, PRIVACY, 23 Dec 2026).
-- What it proves:
-- - with the switch off nothing changes, and nobody can send or open anything;
-- - the email about a ban holds one link, and the database keeps only its scrambled token;
-- - looking at the link starts nothing; the button starts one hour; seven days unopened end it; a new
--   link ends the old one; a lifted ban ends every link;
-- - the copy is the one Download my data makes, without the items that are illegal to share, which are
--   named; a broken rule of ours leaves nothing out;
-- - after a suspected or confirmed sexual image of a child, or with an address that was never
--   confirmed, nothing leaves by itself, and only the right staff send it, with a note in the log;
-- - a check counts only for the reason it was made for, and for a child image case only until the next
--   decision, so an ordinary new link never opens the door for a later case (Vera, 23 Dec 2026);
-- - the email about a ban gives the reasons itself, because a banned person can't sign in to read them
--   (Laura, 23 Dec 2026; DSA art. 17);
-- - a picture opens only with the token, for its owner's link, within the hour.
begin;

create extension if not exists pgtap with schema extensions;

select plan(77);

-- The switch is on since S1-E14-12; this test begins with it off, so it goes off first.
update public.feature_flags set is_enabled = false where key = 'banned_account_rights';

set local storage.operation = 'storage.object.get_authenticated';

-- A fresh password sign-in, as Supabase's tokens carry it in "amr": staff changes need one.
create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
                                                     'timestamp', extract(epoch from now())::bigint)))::text, true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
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
create function pg_temp.member(persona text) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-0000000000' || persona)::uuid;
$$;
-- What our email server gets for one person: the items of their due emails.
create function pg_temp.claimed_items(persona text) returns jsonb language sql security definer as $$
  select coalesce(jsonb_agg(item), '[]'::jsonb)
  from jsonb_array_elements(public.email_worker_claim(
    (select decrypted_secret from vault.decrypted_secrets where name = 'email_worker_key'), 100)) as email,
    jsonb_array_elements(email -> 'items') as item
  where email ->> 'to' = (select users.email from auth.users where users.id = pg_temp.member(persona));
$$;
-- The reasons a claimed list gives for a ban.
create function pg_temp.reasons_in(items jsonb) returns jsonb language sql as $$
  select item -> 'ban_reasons' from jsonb_array_elements(items) as item where item ? 'ban_reasons';
$$;
-- The parts of a claimed list that carry a link.
create function pg_temp.copy_in(items jsonb) returns jsonb language sql as $$
  select item -> 'account_copy' from jsonb_array_elements(items) as item where item ? 'account_copy';
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

create temporary table kept (label text primary key, words text, document jsonb);
grant all on kept to anon, authenticated;
create function pg_temp.kept_words(wanted text) returns text language sql as $$ select words from kept where label = wanted $$;
create function pg_temp.kept_document(wanted text) returns jsonb language sql as $$ select document from kept where label = wanted $$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Only this test's emails are due.
update public.email_outbox set sent_at = now() where sent_at is null;

-- adult_writer (…01) writes a story of three chapters; chapter 3 has a picture, and so has chapter 1.
insert into public.stories (id, user_id, title, slug, language_code, category_id, rating)
  select '00000000-0000-4000-9000-000000062301', pg_temp.member('01'), 'The Harbor', 'the-harbor-623', language_code, category_id, rating
  from public.stories where user_id = pg_temp.member('01') limit 1;
insert into public.chapters (id, user_id, story_id, code, position, draft_title)
  select ('00000000-0000-4000-9100-00000006230' || n)::uuid, pg_temp.member('01'),
    '00000000-0000-4000-9000-000000062301', 'r623000' || n, n, 'Chapter ' || n from generate_series(1, 3) as n;
insert into public.picture_checks (id, user_id, bucket, path, kind, story_id, chapter_id)
  select ('00000000-0000-4000-9200-00000006230' || n)::uuid, pg_temp.member('01'), 'chapter-images', 'r623/' || n || '.png',
    'chapter_picture', '00000000-0000-4000-9000-000000062301', ('00000000-0000-4000-9100-00000006230' || n)::uuid
  from unnest(array[1, 3]) as n;
insert into public.picture_checks (user_id, bucket, path, kind)
  values (pg_temp.member('02'), 'chapter-images', 'r623/teen.png', 'chapter_picture');
insert into storage.objects (bucket_id, name, owner_id) values
  ('chapter-images', 'r623/1.png', pg_temp.member('01')::text), ('chapter-images', 'r623/3.png', pg_temp.member('01')::text),
  ('chapter-images', 'r623/teen.png', pg_temp.member('02')::text);

/* ---------- 1. Off: nothing changes ---------- */

select is((select is_enabled from public.feature_flags where key = 'banned_account_rights'), false,
  'the switch is off');
select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_apply_sanction(pg_temp.member('16'), 'ban', null, null, 'Spam again', 'Spam.') $$,
  'a moderator bans an account while the switch is off');
select is(public.admin_banned_copy(pg_temp.member('16')), null, 'staff see nothing about a copy');
select is(pg_temp.problem($$ select public.admin_send_banned_copy(pg_temp.member('16'), 'Asked by email') $$),
  '23514:not_banned', 'and can''t send one');
reset role;
insert into kept (label, document) values ('off', pg_temp.claimed_items('16'));
select is((select count(*)::integer from jsonb_array_elements(pg_temp.kept_document('off'))), 1, 'the ban email still leaves');
select is(pg_temp.copy_in(pg_temp.kept_document('off')), null, 'without a link');
select is(pg_temp.reasons_in(pg_temp.kept_document('off')) -> 'ban_can_end', 'false'::jsonb,
  'and its reasons still call the ban final (S1-E13-14)');
select is((select count(*)::integer from public.banned_account_copy_links), 0, 'and no link is stored');

/* ---------- 2. On: the ban email holds one link ---------- */

update public.feature_flags set is_enabled = true where key = 'banned_account_rights';
select pg_temp.sign_in('01');
insert into kept (label, document) values ('own copy', public.my_data_export());
-- Two decisions before the ban: chapter 2 breaks our rules, chapter 3 is terrorist content.
reset role;
insert into public.cases (id, reference, user_id, item_type, item_id, source, tier, deadline_at, top_reason, status,
  decision, decided_at, decided_by_user_id)
  select ('00000000-0000-4000-9300-00000006230' || listed.n)::uuid, 'C-623' || listed.n, pg_temp.member('01'), 'chapter',
    ('00000000-0000-4000-9100-00000006230' || listed.n)::uuid, 'report', (select min(tier) from public.cases), now(),
    listed.reason::public.report_reason, 'decided', 'remove', now(), pg_temp.member('10')
  from (values (2, 'harassment'), (3, 'terrorism')) as listed(n, reason);
select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_apply_sanction(pg_temp.member('01'), 'ban', null, null, 'Closed for good', 'Terrorist content.') $$,
  'a moderator bans the writer');
reset role;
insert into kept (label, document) values ('on', pg_temp.claimed_items('01'));
insert into kept (label, words) select 'first', pg_temp.copy_in(pg_temp.kept_document('on')) ->> 'token';
select is(pg_temp.reasons_in(pg_temp.kept_document('on')) ->> 'facts', 'Terrorist content.',
  'the ban email gives the reasons in staff''s words');
select is((select array_agg(key order by key) from unnest(array['action', 'appeal_until', 'automated_decision', 'automated_detection',
    'ground', 'ground_key', 'issued_at', 'item_summary', 'reference']) as key
    where pg_temp.reasons_in(pg_temp.kept_document('on')) ->> key is not null),
  array['action', 'appeal_until', 'automated_decision', 'automated_detection', 'ground', 'ground_key', 'issued_at', 'item_summary', 'reference'],
  'with every part the law asks for: what, about what, the rule, how we found it and the time to appeal');
select is(pg_temp.reasons_in(pg_temp.kept_document('on')) -> 'ban_can_end', 'true', 'and doesn''t call the ban final');
select matches(pg_temp.kept_words('first'), '^[0-9a-f]{64}$', 'the ban email holds a link');
select is(pg_temp.copy_in(pg_temp.kept_document('on')) -> 'days', '7', 'and says how many days it works');
select is(pg_temp.copy_in(pg_temp.kept_document('on')) -> 'left_out',
  '[{"item_type": "chapter", "reason": "terrorism", "reference": "C-6233", "story_title": "The Harbor", "chapter_position": 3}]'::jsonb,
  'it names the item that is illegal to share and why, and not the one that broke our rules');
select is((select token_hash from public.banned_account_copy_links),
  encode(extensions.digest(pg_temp.kept_words('first'), 'sha256'), 'hex'), 'only the scrambled token is stored');
select is((select count(*)::integer from public.banned_account_copy_links as links
  where to_jsonb(links)::text like '%' || pg_temp.kept_words('first') || '%'), 0, 'never the token itself');

/* ---------- 3. The page and the button ---------- */

select pg_temp.sign_out();
select is(public.banned_copy_link('made-up'), '{"outcome": "gone"}'::jsonb, 'a made-up link opens nothing');
select is(public.open_banned_copy('made-up'), '{"outcome": "gone"}'::jsonb, 'and gives no data');
select is(public.open_banned_copy(null), '{"outcome": "gone"}'::jsonb, 'nor does an empty one');
select is(public.banned_copy_link(pg_temp.kept_words('first')) - 'expires_at' - 'left_out',
  '{"outcome": "ok", "state": "ready", "language": "ro", "hours": 1}'::jsonb, 'the page says the copy is ready');
select is(public.banned_copy_link(pg_temp.kept_words('first')) ->> 'state', 'ready',
  'looking again changes nothing, so a mail scanner can''t use the link up');
select set_config('request.headers', jsonb_build_object('x-account-copy-token', pg_temp.kept_words('first'))::text, true);
select is((select count(*)::integer from storage.objects where bucket_id = 'chapter-images' and name like 'r623/%'), 0,
  'denied: chapter_images_select_account_copy: no picture before the button is pressed');
insert into kept (label, document) values ('opened', public.open_banned_copy(pg_temp.kept_words('first')));
select is(pg_temp.kept_document('opened') ->> 'outcome', 'ok', 'the button gives the data file, signed out');
select is(public.banned_copy_link(pg_temp.kept_words('first')) ->> 'state', 'open', 'and starts the hour');
select is(public.open_banned_copy(pg_temp.kept_words('first')) ->> 'open_until', pg_temp.kept_document('opened') ->> 'open_until',
  'a second press within the hour works and doesn''t make it longer');

/* ---------- 4. What the copy holds ---------- */

select is((pg_temp.kept_document('opened') #>> '{document,user_id}')::uuid, pg_temp.member('01'), 'it is the banned person''s file');
select is((select array_agg(key order by key) from jsonb_object_keys(pg_temp.kept_document('opened') #> '{document,tables}') as key),
  (select array_agg(key order by key) from jsonb_object_keys(pg_temp.kept_document('own copy') -> 'tables') as key),
  'with the same parts as Download my data');
select is((select array_agg(chapter ->> 'position' order by chapter ->> 'position')
    from jsonb_array_elements(pg_temp.kept_document('opened') #> '{document,tables,chapters}') as chapter
    where chapter ->> 'story_id' = '00000000-0000-4000-9000-000000062301'), array['1', '2'],
  'the chapter that broke our rules is in it, the illegal one isn''t');
select is((select count(*)::integer from jsonb_array_elements(pg_temp.kept_document('opened') #> '{document,tables,stories}') as story
    where story ->> 'title' = 'The Harbor'), 1, 'the story itself stays');
select is((select array_agg(picture ->> 'path') from jsonb_array_elements(pg_temp.kept_document('opened') #> '{document,tables,picture_checks}') as picture
    where picture ->> 'path' like 'r623/%'), array['r623/1.png'], 'the illegal chapter''s picture is left out with it');
select set_config('request.headers', '{"x-account-copy-token": "another"}', true);
select is((select count(*)::integer from storage.objects where bucket_id = 'chapter-images' and name like 'r623/%'), 0,
  'denied: chapter_images_select_account_copy: another token opens no picture');
select set_config('request.headers', jsonb_build_object('x-account-copy-token', pg_temp.kept_words('first'))::text, true);
select is((select array_agg(name) from storage.objects where bucket_id = 'chapter-images' and name like 'r623/%'),
  array['r623/1.png'], 'allowed: chapter_images_select_account_copy: only their own picture that is in the copy');
select set_config('storage.operation', 'storage.object.list', true);
select is((select count(*)::integer from storage.objects where bucket_id = 'chapter-images' and name like 'r623/%'), 0,
  'denied: chapter_images_select_account_copy: the bucket can''t be listed');
select set_config('storage.operation', 'storage.object.get_authenticated', true);

-- An hour later.
reset role;
update public.banned_account_copy_links set opened_at = now() - interval '61 minutes';
select pg_temp.sign_out();
select is(public.open_banned_copy(pg_temp.kept_words('first')), '{"outcome": "used"}'::jsonb, 'after the hour the link is used up');
select is((select count(*)::integer from storage.objects where bucket_id = 'chapter-images' and name like 'r623/%'), 0,
  'denied: chapter_images_select_account_copy: and opens no picture');

select is(public.banned_copy_link(pg_temp.kept_words('first')) - 'expires_at' - 'language' - 'hours',
  '{"outcome": "ok", "state": "used", "left_out": []}'::jsonb, 'and its answer no longer names what was left out');

/* ---------- 5. A new link ---------- */

select pg_temp.sign_in('12');
select is(pg_temp.problem($$ select public.admin_send_banned_copy(pg_temp.member('01'), 'Asked by email') $$), '42501:',
  'a content editor can''t send a link');
select is(pg_temp.problem($$ select public.admin_banned_copy(pg_temp.member('01')) $$), '42501:', 'or see where the copy stands');
select is((select count(*)::integer from public.banned_account_copy_links), 0,
  'denied: banned_account_copy_links_select_staff: a content editor reads no link');
select pg_temp.sign_in('01');
select is(pg_temp.problem($$ select public.admin_send_banned_copy(pg_temp.member('01'), 'Me') $$), '42501:', 'nor can a member');
select is((select count(*)::integer from public.banned_account_copy_links), 0,
  'denied: banned_account_copy_links_select_staff: a member reads no link');
select pg_temp.sign_in('10');
select is((select count(*)::integer from public.banned_account_copy_links), 1,
  'allowed: banned_account_copy_links_select_staff: a moderator reads when it was sent');
select is(pg_temp.problem($$ select public.admin_send_banned_copy(pg_temp.member('01'), ' ') $$), '23514:note', 'staff write what they checked');
select pg_temp.sign_in('11');
select lives_ok($$ select public.admin_send_banned_copy(pg_temp.member('01'), 'Asked by email from the same address') $$,
  'support staff send a new link');
select lives_ok($$ select public.admin_send_banned_copy(pg_temp.member('01'), 'Pressed twice') $$, 'twice is fine');
select is(public.admin_banned_copy(pg_temp.member('01')) -> 'is_queued', 'true', 'the panel says it is on its way');
reset role;
insert into kept (label, document) values ('again', pg_temp.claimed_items('01'));
select is((select array_agg(item ->> 'kind') from jsonb_array_elements(pg_temp.kept_document('again')) as item),
  array['account_copy'], 'one letter leaves, with only the link');
select is(pg_temp.reasons_in(pg_temp.kept_document('again')), null, 'the reasons left with the ban email');
select is((select row(links.checked_for, links.checked_at, links.checked_by_user_id)::text from public.banned_account_copy_links as links),
  '(,,)', 'nothing needed a check, so none is kept');
update public.email_outbox set sent_at = now() where sent_at is null;
insert into kept (label, words) select 'second', pg_temp.copy_in(pg_temp.kept_document('again')) ->> 'token';
select is((select count(*)::integer from public.audit_log where action = 'banned_copy.link_sent'
  and target_user_id = pg_temp.member('01') and reason = 'Asked by email from the same address'), 1, 'the note is in the staff log');
select pg_temp.sign_out();
select is(public.banned_copy_link(pg_temp.kept_words('first')), '{"outcome": "gone"}'::jsonb, 'the earlier link is gone');
select is(public.banned_copy_link(pg_temp.kept_words('second')) ->> 'state', 'ready', 'the new one is ready');
reset role;
update public.banned_account_copy_links set expires_at = now() - interval '1 minute';
select pg_temp.sign_out();
select is(public.open_banned_copy(pg_temp.kept_words('second')), '{"outcome": "expired"}'::jsonb, 'unopened, it ends after its days');

/* ---------- 6. A sexual image of a child: staff check first ---------- */

reset role;
update public.banned_account_copy_links set expires_at = now() + interval '7 days';
insert into public.cases (id, reference, user_id, item_type, item_id, source, tier, deadline_at, top_reason, is_safeguarding)
  values ('00000000-0000-4000-9300-000000062309', 'C-6239', pg_temp.member('01'), 'picture', '00000000-0000-4000-9200-000000062301',
    'report', (select min(tier) from public.cases), now(), 'child_sexual_content', true);
select pg_temp.sign_out();
select is(public.open_banned_copy(pg_temp.kept_words('second')), '{"outcome": "gone"}'::jsonb,
  'a new case about a sexual image of a child closes a link that is out');
select pg_temp.sign_in('09');
select is(public.admin_banned_copy(pg_temp.member('01')) - 'sent_at' - 'expires_at' - 'opened_at',
  '{"checks": ["safeguarding"], "may_send": false, "is_queued": false, "left_out": null}'::jsonb,
  'staff without the permission learn only that safeguarding staff check it');
select is(pg_temp.problem($$ select public.admin_send_banned_copy(pg_temp.member('01'), 'Checked') $$), '42501:safeguarding',
  'and can''t send it');
select pg_temp.sign_in('10');
select is(pg_temp.problem($$ select public.admin_send_banned_copy(pg_temp.member('01'), 'Checked') $$), '23514:case_open',
  'nobody sends it while the case is open');
reset role;
update public.cases set status = 'decided', decision = 'remove', decided_at = now() - interval '1 hour',
  decided_by_user_id = pg_temp.member('10') where reference = 'C-6239';
select is(public.open_banned_copy(pg_temp.kept_words('second')), '{"outcome": "gone"}'::jsonb,
  'after the decision the link that support staff sent stays closed');
select is(public.issue_banned_copy_link(pg_temp.member('01')), null, 'after the decision nothing leaves by itself');
select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_send_banned_copy(pg_temp.member('01'), 'Copy and message checked') $$,
  'safeguarding staff send it after a check');
reset role;
select is((select array_agg(left_out ->> 'reference') from jsonb_array_elements(pg_temp.copy_in(pg_temp.claimed_items('01')) -> 'left_out') as left_out),
  array['C-6233', 'C-6239'], 'the letter names both left-out items');
select is((select links.checked_for from public.banned_account_copy_links as links where links.user_id = pg_temp.member('01')),
  array['child_image'], 'and we keep what the check was for');
select ok(public.banned_copy_may_go(pg_temp.member('01'), array['child_image'], now()), 'a check after the decision counts');
select ok(not public.banned_copy_may_go(pg_temp.member('01'), array['email_not_confirmed'], now()), 'a check for another reason doesn''t');
insert into public.cases (id, reference, user_id, item_type, item_id, source, tier, deadline_at, top_reason, is_safeguarding,
  status, decision, decided_at, decided_by_user_id)
  values ('00000000-0000-4000-9300-000000062310', 'C-6240', pg_temp.member('01'), 'comment', '00000000-0000-4000-9200-000000062399',
    'report', (select min(tier) from public.cases), now(), 'child_sexual_content', true, 'decided', 'remove', now(), pg_temp.member('10'));
select is(public.issue_banned_copy_link(pg_temp.member('01')), null, 'a newer decision needs a new check');
insert into kept (label, words) select 'comment statement ID', public.issue_statement_of_reasons(pg_temp.member('01'), 'ban', 'law',
  'child_sexual_content', 'A comment.',
  '{"case_id": "00000000-0000-4000-9300-000000062310", "item_type": "comment", "item_id": "00000000-0000-4000-9200-000000062399"}');
insert into kept (label, words) select 'comment statement', statements.reference from public.statements_of_reasons as statements
  where statements.id = pg_temp.kept_words('comment statement ID')::uuid;
select is(public.ban_reasons_json(pg_temp.kept_words('comment statement')) -> 'item_summary', 'null'::jsonb,
  'the reasons never quote a comment that is illegal to share');

-- Both at once (Vera, 23 Dec 2026): the letter could tell a stranger about a case about a child.
update auth.users set email_confirmed_at = null where id = pg_temp.member('01');
select ok(not public.banned_copy_may_go(pg_temp.member('01'), array['child_image'], now() + interval '1 second'),
  'a check of the case alone isn''t enough for an address that was never confirmed');
select pg_temp.sign_in('10');
select is(public.admin_banned_copy(pg_temp.member('01')) -> 'checks', '["child_image", "email_not_confirmed"]'::jsonb,
  'safeguarding staff see both warnings');
select pg_temp.sign_in('09');
select is(public.admin_banned_copy(pg_temp.member('01')) -> 'checks', '["safeguarding", "email_not_confirmed"]'::jsonb,
  'other staff learn nothing about a child');
reset role;
-- The decision is an hour old, so a check now is later than it.
update public.cases set decided_at = now() - interval '1 hour' where reference = 'C-6240';
select pg_temp.sign_in('10');
select public.admin_send_banned_copy(pg_temp.member('01'), 'The case, the message and the address checked');
reset role;
select is((select links.checked_for from public.banned_account_copy_links as links where links.user_id = pg_temp.member('01')),
  array['child_image', 'email_not_confirmed'], 'and both checks are kept');
select isnt(public.issue_banned_copy_link(pg_temp.member('01')), null, 'then the link may leave');
update public.email_outbox set sent_at = now() where sent_at is null;

/* ---------- 7. An address that was never confirmed, and a lifted ban ---------- */

update auth.users set email_confirmed_at = null where id = pg_temp.member('16');
select is(public.banned_copy_checks(pg_temp.member('16')), array['email_not_confirmed'], 'staff first check who is asking');
select is(public.issue_banned_copy_link(pg_temp.member('16')), null, 'so no link leaves by itself');
select pg_temp.sign_in('11');
select public.admin_send_banned_copy(pg_temp.member('16'), 'Answered from the address and named two drafts');
reset role;
insert into kept (label, document) values ('unconfirmed', pg_temp.claimed_items('16'));
insert into kept (label, words) select 'unconfirmed link', pg_temp.copy_in(pg_temp.kept_document('unconfirmed')) ->> 'token';
select is(pg_temp.reasons_in(pg_temp.kept_document('unconfirmed')) ->> 'facts', 'Spam.',
  'the letter gives the reasons, because no ban email could reach that address');
select isnt(pg_temp.kept_words('unconfirmed link'), null, 'after the check the letter leaves');
select pg_temp.sign_in('10');
select public.admin_lift_sanction((select id from public.sanctions where user_id = pg_temp.member('16') and kind = 'ban' and lifted_at is null), 'A mistake');
select pg_temp.sign_out();
select is(public.open_banned_copy(pg_temp.kept_words('unconfirmed link')), '{"outcome": "gone"}'::jsonb,
  'a lifted ban ends the link: the person logs in and downloads the data there');

select * from finish();
rollback;
