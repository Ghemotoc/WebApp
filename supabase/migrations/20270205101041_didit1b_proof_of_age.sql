/**
 * DIDIT-1b: proof of age after a face age check that didn't match (Robert, 11 Dec 2026,
 * 11:26-11:30 UTC; canvas Version 52 boards H10b, H19, H20, H20b, H21, H22 and S12; ADR 0010).
 *
 * Robert's rules:
 * - When Didit's face estimate and the date of birth don't match, the account is read-only and is
 *   never closed automatically (DIDIT-1a opens a manual age check and a support ticket).
 * - The member sends ONE document showing the date of birth: passport, ID card, driving licence,
 *   birth certificate or a school card (11:28 UTC: "Upload", because a 13-year-old in the UK
 *   often has no ID that Didit reads).
 * - A member with no ID of their own asks a parent or guardian, who opens a private link (14 days,
 *   no account) and sends two files: their own ID and the member's birth certificate (11:30 UTC).
 * - A person on the team decides. The files are deleted when they decide, and a nightly job deletes
 *   any file older than 30 days. Only the result, its date and the method are kept. This replaces
 *   the old "never an ID image" line of CLAUDE.md rule 5: proof files are kept only until staff
 *   decide, 30 days at most.
 *
 * What it adds:
 * - The private age-proofs bucket (10 MB; JPG, PNG, WebP, PDF), written by the member under a
 *   random name, read and deleted only by staff who handle accounts (the Users area).
 * - age_proof_files: one row per file a manual age check holds; a file without a row is swept.
 * - age_proof_guardian_links: the parent's or guardian's link (only the token's SHA-256).
 * - manual_age_checks gains proof_route, proof_sent_at, proof_deleted_at and guardian_confirmed.
 * - Member: submit_age_proof(); begin_guardian_age_proof() through our server (signed);
 *   my_age_check() gains `proof`.
 * - Parent or guardian (no account, the token is the key): guardian_age_proof_request(),
 *   submit_guardian_age_proof() and decline_guardian_age_proof(); the age-proofs Edge Function
 *   calls issue_guardian_age_proof_names() to hand out two signed upload addresses.
 * - Staff: admin_manual_age_checks() gains has_proof and proof_expired; admin_manual_age_check()
 *   is the record page (S12); admin_open_age_proof() logs each view; admin_decide_manual_age_check()
 *   refuses while a file is still in Storage, then answers on the ticket and closes it on a pass.
 * - purge_old_age_proofs() nightly (03:23 UTC) and storage_files_to_sweep() sweeping age proofs
 *   that no row points at after one hour.
 * Personal data: the proof files (30 days at most) and the guardian's email (until the link is
 * used, declined or 30 days past its end). Never logged (rule 12).
 * Who calls it: src/features/age-check/ (member and guardian pages), src/features/staff/ (S12),
 * server/age-check-guardian.ts, supabase/functions/age-proofs and pg_cron.
 * Tests: supabase/tests/database/502-didit1b-proof-of-age.test.sql.
 */

/* ---------- 1. Settings and the automatic answers ---------- */

insert into public.settings (key, value, is_public, description) values
  ('age_proof_keep_days', '30'::jsonb, false,
   'Days a proof-of-age file is kept at most before the nightly job deletes it (DIDIT-1b; Robert, 11 Dec 2026).'),
  ('age_proof_link_days', '14'::jsonb, false,
   'Days a parent''s or guardian''s proof-of-age link works (DIDIT-1b, board H20b).')
on conflict (key) do nothing;

-- The answers the ticket gets when staff decide, editable in Support › Canned replies. Their ids
-- are fixed so the database finds them again. {{name}}, {{result}}, {{reason}} and {{deleted_on}} are filled
-- in by answer_age_check_ticket(), which admin_decide_manual_age_check() calls.
insert into public.support_canned_replies (id, title, body_ro, body_en) values (
  '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e01',
  'Age check: age confirmed',
  E'Bună, {{name}},\n\nVârsta e confirmată: {{result}}. Contul poate scrie din nou.\n\n{{reason}}\n\nDovada a fost ștearsă pe {{deleted_on}}. Păstrăm doar rezultatul, data și metoda.\n\nEchipa de suport',
  E'Hi {{name}},\n\nAge confirmed: {{result}}. The account can write again.\n\n{{reason}}\n\nThe proof was deleted on {{deleted_on}}. We keep only the result, its date and the method.\n\nThe support team'
), (
  '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e02',
  'Age check: age not confirmed',
  E'Bună, {{name}},\n\nNu am putut confirma vârsta din document.\n\n{{reason}}\n\nFișierul a fost șters pe {{deleted_on}}. Poți trimite alt document din pagina Verificarea vârstei. Contul rămâne deschis pentru citit; nu îl închidem pentru asta.\n\nEchipa de suport',
  E'Hi {{name}},\n\nWe couldn''t confirm the age from the document.\n\n{{reason}}\n\nThe file was deleted on {{deleted_on}}. Send another document from the Age check page. The account stays open for reading; we never close it for this.\n\nThe support team'
) on conflict (id) do nothing;

-- A note the system writes itself (a parent or guardian said "Not for me") has no author either.
alter table public.support_ticket_messages
  drop constraint support_ticket_messages_staff_have_an_author;
alter table public.support_ticket_messages
  add constraint support_ticket_messages_staff_have_an_author check (
    kind = 'from_requester' or author_user_id is not null
    or (kind in ('staff_reply', 'internal_note') and is_automatic));

/* ---------- 2. The private bucket ---------- */

-- Private: only staff who handle accounts read it. 10 MB; a picture redrawn without its metadata
-- may arrive as WebP (src/features/pictures/lib/preparePicture.ts), so WebP is accepted too.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('age-proofs', 'age-proofs', false, 10485760,
  array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do nothing;

/* ---------- 3. What a manual check holds ---------- */

alter table public.manual_age_checks
  add column proof_route text,
  add column proof_sent_at timestamptz,
  add column proof_deleted_at timestamptz,
  add column guardian_confirmed boolean not null default false,
  add constraint manual_age_checks_proof_route_known check (proof_route is null or proof_route in ('own', 'guardian'));

comment on column public.manual_age_checks.proof_route is
  'Who sent the proof: own (the member''s document) or guardian (a parent''s or guardian''s ID and the birth certificate); kept as the method (DIDIT-1b).';
comment on column public.manual_age_checks.proof_sent_at is
  'When the latest proof arrived; the files go 30 days after it at the latest (DIDIT-1b).';
comment on column public.manual_age_checks.proof_deleted_at is
  'When the proof files were deleted: at the decision, or by the nightly job after 30 days (DIDIT-1b).';
comment on column public.manual_age_checks.guardian_confirmed is
  'The parent or guardian ticked that they are the member''s parent or guardian (board H21).';

create table public.age_proof_files (
  id uuid primary key default gen_random_uuid(),
  -- The member whose age the file proves (CLAUDE.md rule 15), whoever sent it.
  user_id uuid not null references public.profiles (id) on delete cascade,
  manual_age_check_id uuid not null references public.manual_age_checks (id) on delete cascade,
  -- The file's name in the age-proofs bucket: a random uuid and its ending, never the user ID.
  object_name text not null unique,
  -- own_document (the member's), guardian_id or birth_certificate (the parent's or guardian's two).
  role text not null,
  -- For own_document: what kind of document the member said it is.
  document_kind text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint age_proof_files_role_known check (role in ('own_document', 'guardian_id', 'birth_certificate')),
  constraint age_proof_files_kind_known check (
    (role = 'own_document' and document_kind in ('passport', 'id_card', 'driving_licence', 'birth_certificate', 'school_card'))
    or (role <> 'own_document' and document_kind is null)),
  constraint age_proof_files_name_shape check (
    object_name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpe?g|png|webp|pdf)$')
);

comment on table public.age_proof_files is
  'kind: user_action
One proof-of-age file a manual age check holds, until staff decide or 30 days pass (DIDIT-1b). A file in the age-proofs bucket with no row here is swept.';
comment on column public.age_proof_files.user_id is
  'The member whose age the file proves; never shown publicly (rule 15).';

create index age_proof_files_check_idx on public.age_proof_files (manual_age_check_id);
create index age_proof_files_user_idx on public.age_proof_files (user_id);

create trigger age_proof_files_set_updated_at
  before update on public.age_proof_files
  for each row execute function public.set_updated_at();
create trigger age_proof_files_refuse_user_id_change
  before update on public.age_proof_files
  for each row execute function public.refuse_user_id_change('user_id');

alter table public.age_proof_files enable row level security;

-- The member reads which files wait (never the files themselves); every write goes through the
-- functions below.
grant select on public.age_proof_files to authenticated;

/**
 * age_proof_files_select_own: the member reads the rows of the proof files that wait for staff
 * (kind and date), so the page can say what was sent (GDPR art. 15). Staff read them only
 * through admin_manual_age_check().
 */
create policy age_proof_files_select_own
  on public.age_proof_files for select to authenticated
  using (user_id = (select auth.uid()));

comment on policy age_proof_files_select_own on public.age_proof_files is
  'Allows a member to read the rows of their own proof-of-age files (DIDIT-1b).';

create table public.age_proof_guardian_links (
  id uuid primary key default gen_random_uuid(),
  -- The member the parent or guardian helps (CLAUDE.md rule 15).
  user_id uuid not null references public.profiles (id) on delete cascade,
  manual_age_check_id uuid not null references public.manual_age_checks (id) on delete cascade,
  -- Where the link went. Personal data: read by the member and our server only, never logged.
  guardian_email text not null,
  -- The language of the email and of the page it opens: en or ro.
  language text not null,
  -- Only the SHA-256 of the link's token, so a database read never gives the link away.
  token_hash text not null unique,
  -- sent, then used, declined or replaced.
  status text not null default 'sent',
  -- The two file names the age-proofs Edge Function handed out for this link, in the order
  -- (guardian ID, birth certificate); empty until the guardian picks the files.
  issued_names text[] not null default '{}',
  expires_at timestamptz not null,
  answered_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint age_proof_guardian_links_status_known check (status in ('sent', 'used', 'declined', 'replaced')),
  constraint age_proof_guardian_links_language_known check (language in ('en', 'ro')),
  constraint age_proof_guardian_links_email_shape check (
    char_length(guardian_email) between 6 and 254 and guardian_email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  constraint age_proof_guardian_links_two_names check (cardinality(issued_names) in (0, 2))
);

comment on table public.age_proof_guardian_links is
  'kind: user_action
A private link a member sent to a parent or guardian to send proof of age for them (DIDIT-1b, boards H20b and H21). Only the token''s SHA-256 is kept.';
comment on column public.age_proof_guardian_links.user_id is
  'The member the parent or guardian helps; never shown publicly (rule 15).';
comment on column public.age_proof_guardian_links.guardian_email is
  'Personal data: only the member and our server read it; never logged (rule 12). Deleted with the row 30 days after the link ends.';

create index age_proof_guardian_links_user_idx on public.age_proof_guardian_links (user_id, created_at desc);
create unique index age_proof_guardian_links_one_sent on public.age_proof_guardian_links (user_id) where status = 'sent';

create trigger age_proof_guardian_links_set_updated_at
  before update on public.age_proof_guardian_links
  for each row execute function public.set_updated_at();
create trigger age_proof_guardian_links_refuse_user_id_change
  before update on public.age_proof_guardian_links
  for each row execute function public.refuse_user_id_change('user_id');

alter table public.age_proof_guardian_links enable row level security;

grant select on public.age_proof_guardian_links to authenticated;

/**
 * age_proof_guardian_links_select_own: the member reads the links they sent (the address and
 * whether it was used), so the page can say "Sent to …" and offer Send again (board H20b). The
 * parent or guardian reads their side only through guardian_age_proof_request() with the token.
 */
create policy age_proof_guardian_links_select_own
  on public.age_proof_guardian_links for select to authenticated
  using (user_id = (select auth.uid()));

comment on policy age_proof_guardian_links_select_own on public.age_proof_guardian_links is
  'Allows a member to read the proof-of-age links they sent to a parent or guardian (DIDIT-1b).';

/* ---------- 4. Who may send proof ---------- */

/**
 * age_proof_can_send: whether a member may send proof of age now: a manual age check is open
 * for them, or their check failed and the latest manual check was refused (they send another
 * document; the account stays read-only, never closed).
 * Input: the profile row. Returns: true or false. Internal.
 */
create or replace function public.age_proof_can_send(person public.profiles)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select person.id is not null and person.deleted_at is null and (
    exists (select 1 from public.manual_age_checks
            where manual_age_checks.user_id = person.id and manual_age_checks.status = 'open')
    or (person.age_check_result = 'failed' and coalesce((
          select latest.status = 'refused' from public.manual_age_checks as latest
          where latest.user_id = person.id
          order by latest.created_at desc
          limit 1), false)));
$$;

comment on function public.age_proof_can_send(public.profiles) is
  'Internal: whether a member may send proof of age now (DIDIT-1b).';
revoke execute on function public.age_proof_can_send(public.profiles) from public, anon, authenticated;

/**
 * open_manual_age_check_for_proof: the open manual check proof goes to, opened when the latest one
 * was refused. Input: the member's ID. Returns: the open check's id. Internal.
 */
create or replace function public.open_manual_age_check_for_proof(person_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  open_id uuid;
begin
  select manual_age_checks.id into open_id from public.manual_age_checks
  where manual_age_checks.user_id = person_id and manual_age_checks.status = 'open'
  for update;
  if open_id is null then
    insert into public.manual_age_checks (user_id) values (person_id) returning id into open_id;
  end if;
  return open_id;
end;
$$;

comment on function public.open_manual_age_check_for_proof(uuid) is
  'Internal: the open manual age check a proof goes to, opened when needed (DIDIT-1b).';
revoke execute on function public.open_manual_age_check_for_proof(uuid) from public, anon, authenticated;

/**
 * drop_waiting_proof_files: forgets the files a manual check holds and marks the proof deleted,
 * so the storage sweep removes any file still in the bucket. Input: the check. Internal.
 */
create or replace function public.drop_waiting_proof_files(check_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.age_proof_files where age_proof_files.manual_age_check_id = check_id;
$$;

comment on function public.drop_waiting_proof_files(uuid) is
  'Internal: forgets a manual age check''s proof files so the sweep deletes them (DIDIT-1b).';
revoke execute on function public.drop_waiting_proof_files(uuid) from public, anon, authenticated;

/* ---------- 5. The member's own document ---------- */

/**
 * age_proof_upload_allowed: may the signed-in member add this proof file? Only someone who may send
 * proof now, under a fresh random name with a known ending ("<uuid>.pdf"), never the user ID.
 * Input: the path inside the bucket. Where it fits: the age_proofs_insert_own policy.
 */
create or replace function public.age_proof_upload_allowed(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(object_name, '') ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpe?g|png|webp|pdf)$'
    and split_part(object_name, '.', 1) <> (select auth.uid())::text
    and public.age_proof_can_send(
      (select profiles from public.profiles where profiles.id = (select auth.uid())));
$$;

comment on function public.age_proof_upload_allowed(text) is
  'True for a member who may send proof of age, under a random file name (DIDIT-1b).';
revoke execute on function public.age_proof_upload_allowed(text) from public, anon;
grant execute on function public.age_proof_upload_allowed(text) to authenticated;

/**
 * Policy age_proofs_insert_own: a member whose age check needs proof adds one document. Why: a
 * person on the team must see it to decide (Robert, 11 Dec 2026). The member can't read it back,
 * list or change it.
 */
create policy age_proofs_insert_own
  on storage.objects for insert to authenticated
  with check (bucket_id = 'age-proofs' and public.age_proof_upload_allowed(name));

comment on policy age_proofs_insert_own on storage.objects is
  'Allows a member who must send proof of age to add a file under a random name (DIDIT-1b).';

/**
 * Policy age_proofs_select_staff: staff who handle accounts (owner, admin, moderators: the Users
 * area) read a proof. Why: they decide the manual age check; nobody else ever sees it, view-only
 * staff included (board S12).
 */
create policy age_proofs_select_staff
  on storage.objects for select to authenticated
  using (bucket_id = 'age-proofs' and (select public.staff_may('users', 'act')));

comment on policy age_proofs_select_staff on storage.objects is
  'Allows staff who handle accounts to read proof-of-age files (DIDIT-1b).';

/**
 * Policy age_proofs_delete_staff: the same staff delete a proof. Why: it is deleted as soon as they
 * decide; admin_decide_manual_age_check() refuses until it is gone.
 */
create policy age_proofs_delete_staff
  on storage.objects for delete to authenticated
  using (bucket_id = 'age-proofs' and (select public.staff_may('users', 'act')));

comment on policy age_proofs_delete_staff on storage.objects is
  'Allows staff who handle accounts to delete a proof-of-age file when they decide (DIDIT-1b).';

/**
 * submit_age_proof: puts the member's uploaded document in the manual age check (board H20). A
 * second document replaces the first; a link sent to a parent or guardian stops working.
 * Inputs: the kind (passport, id_card, driving_licence, birth_certificate or school_card) and the
 *   file's name in the age-proofs bucket, which the member uploaded.
 * Returns: { outcome: 'ok', delete_by } (the latest date the file is deleted).
 * Errors: insufficient_privilege when signed out; check_violation with hint not_available,
 *   unknown_kind or no_file (no such file of the member's).
 */
create or replace function public.submit_age_proof(document_kind text, object_name text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  person public.profiles;
  check_id uuid;
begin
  -- Step 1: a signed-in member who may send proof now.
  if (select auth.uid()) is null then
    raise exception 'Sign in to send proof of age.' using errcode = 'insufficient_privilege';
  end if;
  select * into person from public.profiles where profiles.id = (select auth.uid()) for update;
  if not public.age_proof_can_send(person) then
    raise exception 'Proof of age isn''t needed now.' using errcode = 'check_violation', hint = 'not_available';
  end if;
  if submit_age_proof.document_kind is null or submit_age_proof.document_kind not in
      ('passport', 'id_card', 'driving_licence', 'birth_certificate', 'school_card') then
    raise exception 'Pick the kind of document.' using errcode = 'check_violation', hint = 'unknown_kind';
  end if;
  -- Step 2: the file is there and is the member's own.
  if not exists (select 1 from storage.objects
                 where objects.bucket_id = 'age-proofs' and objects.name = submit_age_proof.object_name
                   and objects.owner_id = person.id::text) then
    raise exception 'Upload the file first.' using errcode = 'check_violation', hint = 'no_file';
  end if;
  -- Step 3: the open check takes this file; an earlier one goes (the sweep deletes it) and a
  -- link sent to a parent or guardian stops working.
  check_id := public.open_manual_age_check_for_proof(person.id);
  perform public.drop_waiting_proof_files(check_id);
  update public.age_proof_guardian_links set status = 'replaced'
  where age_proof_guardian_links.user_id = person.id and age_proof_guardian_links.status = 'sent';
  insert into public.age_proof_files (user_id, manual_age_check_id, object_name, role, document_kind)
  values (person.id, check_id, submit_age_proof.object_name, 'own_document', submit_age_proof.document_kind);
  update public.manual_age_checks
  set proof_route = 'own', proof_sent_at = now(), proof_deleted_at = null, guardian_confirmed = false
  where manual_age_checks.id = check_id;
  return jsonb_build_object('outcome', 'ok', 'delete_by', public.age_proof_delete_by(now()));
end;
$$;

/**
 * age_proof_delete_by: the latest day a proof sent at a moment is deleted (30 days on, setting
 * age_proof_keep_days). Input: when it was sent. Returns: the date. Internal and for the pages.
 */
create or replace function public.age_proof_delete_by(sent_at timestamptz)
returns date
language sql
stable
security definer
set search_path = ''
as $$
  select (sent_at + make_interval(days => public.keep_setting('age_proof_keep_days', 30)))::date;
$$;

comment on function public.age_proof_delete_by(timestamptz) is
  'Internal: the latest day a proof-of-age file sent at a moment is deleted (DIDIT-1b).';
revoke execute on function public.age_proof_delete_by(timestamptz) from public, anon, authenticated;

comment on function public.submit_age_proof(text, text) is
  'A member sends one document as proof of age to the manual age check (DIDIT-1b, board H20).';
revoke execute on function public.submit_age_proof(text, text) from public, anon;
grant execute on function public.submit_age_proof(text, text) to authenticated;

/* ---------- 6. The parent or guardian route ---------- */

/**
 * begin_guardian_age_proof: stores a new link for a parent or guardian, replacing a waiting one
 * (Send again, Change email; board H20b). Only our server can call it usefully: it made the token
 * and signs "guardian|<user ID>|<email>|<language>|<token hash>" with the age check secret.
 * Inputs: the email, the language (en or ro), the token's SHA-256 (hex) and the signature.
 * Returns: { outcome: 'ok', handle, display_name, expires_at } for the email.
 * Errors: insufficient_privilege when signed out or unsigned; check_violation with hint
 *   not_available, unknown_language, bad_email, own_email (the account's own address) or too_soon
 *   (a second email within a minute).
 */
create or replace function public.begin_guardian_age_proof(
  guardian_email text,
  language text,
  token_hash text,
  signature text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  wanted_email text := lower(btrim(coalesce(begin_guardian_age_proof.guardian_email, '')));
  person public.profiles;
  waiting public.age_proof_guardian_links;
  check_id uuid;
  new_link public.age_proof_guardian_links;
begin
  -- Step 1: signed in, and the request came from our server.
  if me is null or not public.age_check_is_signed(
      'guardian|' || me || '|' || wanted_email || '|' || coalesce(begin_guardian_age_proof.language, '')
        || '|' || coalesce(begin_guardian_age_proof.token_hash, ''), signature) then
    raise exception 'This request wasn''t signed by our server.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: only while proof is needed, with a language and an address that make sense.
  select * into person from public.profiles where profiles.id = me for update;
  if not public.age_proof_can_send(person) then
    raise exception 'Proof of age isn''t needed now.' using errcode = 'check_violation', hint = 'not_available';
  end if;
  if begin_guardian_age_proof.language is null or begin_guardian_age_proof.language not in ('en', 'ro') then
    raise exception 'Unknown language.' using errcode = 'check_violation', hint = 'unknown_language';
  end if;
  if char_length(wanted_email) not between 6 and 254 or wanted_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'Check the email.' using errcode = 'check_violation', hint = 'bad_email';
  end if;
  -- Step 3: never the account's own address, and no flood of emails (board H20b).
  if exists (select 1 from auth.users where users.id = me and lower(users.email) = wanted_email) then
    raise exception 'That''s the email of this account.' using errcode = 'check_violation', hint = 'own_email';
  end if;
  select * into waiting from public.age_proof_guardian_links
  where age_proof_guardian_links.user_id = me and age_proof_guardian_links.status = 'sent' for update;
  if waiting.created_at > now() - interval '1 minute' then
    raise exception 'Wait a minute before sending again.' using errcode = 'check_violation', hint = 'too_soon';
  end if;
  -- Step 4: the old link stops working; the new one goes to the open manual check.
  update public.age_proof_guardian_links set status = 'replaced' where age_proof_guardian_links.id = waiting.id;
  check_id := public.open_manual_age_check_for_proof(me);
  insert into public.age_proof_guardian_links (user_id, manual_age_check_id, guardian_email, language,
    token_hash, expires_at)
  values (me, check_id, wanted_email, begin_guardian_age_proof.language,
    lower(begin_guardian_age_proof.token_hash),
    now() + make_interval(days => public.keep_setting('age_proof_link_days', 14)))
  returning * into new_link;
  return jsonb_build_object(
    'outcome', 'ok',
    'handle', person.handle,
    'display_name', coalesce(nullif(btrim(person.pen_name), ''), '@' || person.handle),
    'expires_at', new_link.expires_at);
end;
$$;

comment on function public.begin_guardian_age_proof(text, text, text, text) is
  'Stores a signed proof-of-age link for a parent or guardian of the signed-in member (DIDIT-1b, board H20b).';
revoke execute on function public.begin_guardian_age_proof(text, text, text, text) from public, anon;
grant execute on function public.begin_guardian_age_proof(text, text, text, text) to authenticated;

/**
 * guardian_link_by_token: the link a token points to, locked for an answer. Input: the raw token.
 * Returns: the row, or an empty row. Internal.
 */
create or replace function public.guardian_link_by_token(raw_token text)
returns public.age_proof_guardian_links
language sql
security definer
set search_path = ''
as $$
  select * from public.age_proof_guardian_links
  where age_proof_guardian_links.token_hash = encode(extensions.digest(coalesce(raw_token, ''), 'sha256'), 'hex')
  for update;
$$;

comment on function public.guardian_link_by_token(text) is
  'Internal: finds a parent''s or guardian''s proof-of-age link by its token (DIDIT-1b).';
revoke execute on function public.guardian_link_by_token(text) from public, anon, authenticated;

/**
 * guardian_link_state: what a link can do now: ok, expired, used, declined or gone (replaced, or
 * the account deleted). Input: the link row. Returns: the word. Internal.
 */
create or replace function public.guardian_link_state(link public.age_proof_guardian_links)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when link.id is null or link.status = 'replaced' then 'gone'
    when not exists (select 1 from public.profiles
                     where profiles.id = link.user_id and profiles.deleted_at is null) then 'gone'
    when link.status = 'used' then 'used'
    when link.status = 'declined' then 'declined'
    when link.expires_at <= now() then 'expired'
    else 'ok'
  end;
$$;

comment on function public.guardian_link_state(public.age_proof_guardian_links) is
  'Internal: whether a proof-of-age link still works (DIDIT-1b).';
revoke execute on function public.guardian_link_state(public.age_proof_guardian_links) from public, anon, authenticated;

/**
 * guardian_age_proof_request: what the parent's or guardian's page shows, read with the link's
 * token (the token is the secret, so anyone holding the link may read it; board H21).
 * Input: the raw token. Returns: { outcome: ok | expired | used | declined | gone, language,
 *   handle, display_name, expires_at }: display_name is the pen name, or else @username, never
 *   a real name (Robert, 11 Dec 2026). Never the user ID, the date of birth or any email.
 */
create or replace function public.guardian_age_proof_request(token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  link public.age_proof_guardian_links;
  person public.profiles;
  state text;
begin
  -- Step 1: the link and whether it still works.
  select * into link from public.age_proof_guardian_links
  where age_proof_guardian_links.token_hash = encode(extensions.digest(coalesce(token, ''), 'sha256'), 'hex');
  state := public.guardian_link_state(link);
  if state = 'gone' then
    return jsonb_build_object('outcome', 'gone');
  end if;
  -- Step 2: only what the page names: the member's username and display name.
  select * into person from public.profiles where profiles.id = link.user_id;
  return jsonb_build_object(
    'outcome', state,
    'language', link.language,
    'handle', person.handle,
    'display_name', coalesce(nullif(btrim(person.pen_name), ''), '@' || person.handle),
    'expires_at', link.expires_at);
end;
$$;

comment on function public.guardian_age_proof_request(text) is
  'What a parent or guardian sees from a proof-of-age link, read with its token (DIDIT-1b, board H21).';
revoke execute on function public.guardian_age_proof_request(text) from public;
grant execute on function public.guardian_age_proof_request(text) to anon, authenticated;

/**
 * issue_guardian_age_proof_names: hands out two fresh file names for a working link, one for the
 * parent's or guardian's ID and one for the birth certificate, and remembers them, so only those
 * two names can be sent with this link. Called by the age-proofs Edge Function, which then signs an
 * upload address for each (the guardian has no account, so Storage can't check them by sign-in).
 * Inputs: the raw token and each file's ending (jpg, jpeg, png, webp or pdf).
 * Returns: { outcome: 'ok', guardian_id, birth_certificate } (the names) or { outcome: <state> }.
 * Errors: check_violation (hint unknown_ending).
 */
create or replace function public.issue_guardian_age_proof_names(
  token text,
  guardian_id_ending text,
  certificate_ending text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  link public.age_proof_guardian_links;
  state text;
  names text[];
begin
  -- Step 1: a working link and two known endings.
  link := public.guardian_link_by_token(token);
  state := public.guardian_link_state(link);
  if state <> 'ok' then
    return jsonb_build_object('outcome', state);
  end if;
  if lower(coalesce(guardian_id_ending, '')) !~ '^(jpe?g|png|webp|pdf)$'
     or lower(coalesce(certificate_ending, '')) !~ '^(jpe?g|png|webp|pdf)$' then
    raise exception 'Unknown file ending.' using errcode = 'check_violation', hint = 'unknown_ending';
  end if;
  -- Step 2: two random names, remembered on the link (a new pair replaces an unsent one).
  names := array[gen_random_uuid()::text || '.' || lower(guardian_id_ending),
                 gen_random_uuid()::text || '.' || lower(certificate_ending)];
  update public.age_proof_guardian_links set issued_names = names
  where age_proof_guardian_links.id = link.id;
  return jsonb_build_object('outcome', 'ok', 'guardian_id', names[1], 'birth_certificate', names[2]);
end;
$$;

comment on function public.issue_guardian_age_proof_names(text, text, text) is
  'Edge Function only: two file names for a parent''s or guardian''s proof of age (DIDIT-1b).';
revoke execute on function public.issue_guardian_age_proof_names(text, text, text) from public, anon, authenticated;
grant execute on function public.issue_guardian_age_proof_names(text, text, text) to service_role;

/**
 * submit_guardian_age_proof: the parent or guardian sends the two files (board H21): their ID and
 * the member's birth certificate, with the tick that they are the parent or guardian.
 * Inputs: the raw token and is_guardian (the tick). The two files are the ones the link was given.
 * Returns: { outcome: 'ok', delete_by } or { outcome: <state> } for a link that no longer works.
 * Errors: check_violation with hint tick_needed or no_file (a file isn't in the bucket yet).
 */
create or replace function public.submit_guardian_age_proof(token text, is_guardian boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  link public.age_proof_guardian_links;
  state text;
  check_id uuid;
begin
  -- Step 1: a working link, the tick and both files in the bucket.
  link := public.guardian_link_by_token(token);
  state := public.guardian_link_state(link);
  if state <> 'ok' then
    return jsonb_build_object('outcome', state);
  end if;
  if not coalesce(is_guardian, false) then
    raise exception 'Tick that you are the parent or guardian.' using errcode = 'check_violation', hint = 'tick_needed';
  end if;
  if cardinality(link.issued_names) <> 2 or (
       select count(*) from storage.objects
       where objects.bucket_id = 'age-proofs' and objects.name = any (link.issued_names)) <> 2 then
    raise exception 'Upload both files first.' using errcode = 'check_violation', hint = 'no_file';
  end if;
  -- Step 2: the files go to the member's open manual check, replacing what it held.
  check_id := public.open_manual_age_check_for_proof(link.user_id);
  perform public.drop_waiting_proof_files(check_id);
  insert into public.age_proof_files (user_id, manual_age_check_id, object_name, role)
  values (link.user_id, check_id, link.issued_names[1], 'guardian_id'),
         (link.user_id, check_id, link.issued_names[2], 'birth_certificate');
  update public.manual_age_checks
  set proof_route = 'guardian', proof_sent_at = now(), proof_deleted_at = null, guardian_confirmed = true
  where manual_age_checks.id = check_id;
  -- Step 3: the link is used once.
  update public.age_proof_guardian_links set status = 'used', answered_at = now()
  where age_proof_guardian_links.id = link.id;
  return jsonb_build_object('outcome', 'ok', 'delete_by', public.age_proof_delete_by(now()));
end;
$$;

comment on function public.submit_guardian_age_proof(text, boolean) is
  'A parent or guardian sends their ID and the member''s birth certificate with the link (DIDIT-1b, board H21).';
revoke execute on function public.submit_guardian_age_proof(text, boolean) from public;
grant execute on function public.submit_guardian_age_proof(text, boolean) to anon, authenticated;

/**
 * decline_guardian_age_proof: "Not for me" (board H21): ends the link and tells the team with a
 * note on the member's age-check ticket, which stays open.
 * Input: the raw token. Returns: { outcome: 'ok' } or { outcome: <state> }.
 */
create or replace function public.decline_guardian_age_proof(token text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  link public.age_proof_guardian_links;
  state text;
  ticket_id uuid;
begin
  -- Step 1: a working link ends.
  link := public.guardian_link_by_token(token);
  state := public.guardian_link_state(link);
  if state <> 'ok' then
    return jsonb_build_object('outcome', state);
  end if;
  update public.age_proof_guardian_links set status = 'declined', answered_at = now()
  where age_proof_guardian_links.id = link.id;
  -- Step 2: a note for the team on the open age-check ticket, when there is one.
  ticket_id := public.open_age_check_ticket_of(link.user_id);
  if ticket_id is not null then
    insert into public.support_ticket_messages (ticket_id, kind, author_user_id, body, channel, is_automatic)
    values (ticket_id, 'internal_note', null,
      'The person the proof-of-age link went to chose "Not for me". The link no longer works.', 'in_app', true);
  end if;
  return jsonb_build_object('outcome', 'ok');
end;
$$;

/**
 * open_age_check_ticket_of: the member's open age-check support ticket (tag age-check), or null.
 * Input: the member's ID. Returns: the ticket's id. Internal.
 */
create or replace function public.open_age_check_ticket_of(person_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select support_tickets.id from public.support_tickets
  where support_tickets.requester_user_id = person_id
    and 'age-check' = any (support_tickets.tags)
    and support_tickets.status not in ('solved', 'closed')
  order by support_tickets.created_at desc
  limit 1;
$$;

comment on function public.open_age_check_ticket_of(uuid) is
  'Internal: a member''s open age-check support ticket (DIDIT-1b).';
revoke execute on function public.open_age_check_ticket_of(uuid) from public, anon, authenticated;

comment on function public.decline_guardian_age_proof(text) is
  'A parent or guardian says the proof-of-age link isn''t for them; the team gets a note (DIDIT-1b, board H21).';
revoke execute on function public.decline_guardian_age_proof(text) from public;
grant execute on function public.decline_guardian_age_proof(text) to anon, authenticated;

/* ---------- 7. What the member's pages read ---------- */

/**
 * latest_age_proof: the member's proof as the Age check page, the ticket and Home show it.
 * Input: the profile row. Returns: { can_send, route, sent_at, delete_by, deleted_at, ticket_id,
 *   guardian: { email, status, expires_at, sent_at } or null }. Internal: my_age_check().
 */
create or replace function public.latest_age_proof(person public.profiles)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'can_send', public.age_proof_can_send(person),
    'route', latest.proof_route,
    'sent_at', latest.proof_sent_at,
    'delete_by', case when latest.proof_sent_at is not null and latest.proof_deleted_at is null
                      then public.age_proof_delete_by(latest.proof_sent_at) end,
    'deleted_at', latest.proof_deleted_at,
    'ticket_id', public.open_age_check_ticket_of(person.id),
    'guardian', (
      select jsonb_build_object('email', links.guardian_email, 'status', links.status,
        'expires_at', links.expires_at, 'sent_at', links.created_at)
      from public.age_proof_guardian_links as links
      where links.user_id = person.id and links.status in ('sent', 'declined')
      order by links.created_at desc
      limit 1))
  from (select 1) as anchor
  left join lateral (
    select * from public.manual_age_checks
    where manual_age_checks.user_id = person.id
    order by manual_age_checks.created_at desc
    limit 1) as latest on true;
$$;

comment on function public.latest_age_proof(public.profiles) is
  'Internal: a member''s proof of age as their pages show it (DIDIT-1b).';
revoke execute on function public.latest_age_proof(public.profiles) from public, anon, authenticated;

/**
 * my_age_check: as in DIDIT-1a, plus `proof` (latest_age_proof()): whether proof can be sent, how
 * and when it was, when the file goes, and the parent's or guardian's link.
 * Returns: { outcome, result, checked_at, method, threshold, face_minimum_age, can_start,
 *   is_checking, needs_check, can_ask_manual, manual_check, proof } or { outcome: not_found }.
 * Errors: insufficient_privilege when nobody is signed in.
 * Where it fits: the Age check pages (H10b, H20, H22), Home's notice and server/age-check.ts.
 */
create or replace function public.my_age_check()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  person public.profiles;
  state public.account_status;
begin
  -- Step 1: signed in, with a live profile.
  if (select auth.uid()) is null then
    raise exception 'Sign in to check your age.' using errcode = 'insufficient_privilege';
  end if;
  select * into person from public.profiles
  where profiles.id = (select auth.uid()) and profiles.deleted_at is null;
  if not found then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: what the account state says about the check, the manual route and the proof.
  state := public.account_state(person.id);
  return jsonb_build_object(
    'outcome', 'ok',
    'result', person.age_check_result,
    'checked_at', person.age_checked_at,
    'method', person.age_check_method,
    'threshold', public.age_check_threshold_for(person),
    'face_minimum_age', public.face_check_minimum_age(person),
    'can_start', public.age_check_can_start_for(person),
    'is_checking', exists (
      select 1 from public.age_check_sessions
      where age_check_sessions.user_id = person.id and age_check_sessions.expires_at > now()),
    'needs_check', state in ('age_check_pending', 'age_check_failed'),
    'can_ask_manual', public.age_check_can_ask_manual(person),
    'manual_check', public.latest_manual_age_check(person.id),
    'proof', public.latest_age_proof(person));
end;
$$;

/* ---------- 8. Staff: the queue, the record, the file and the decision ---------- */

drop function public.admin_manual_age_checks();

/**
 * admin_manual_age_checks: as in S1-E2-08b, plus has_proof (a file waits) and proof_expired (the
 * nightly job deleted the file after 30 days before anyone decided; those come first, board S12).
 * Returns: per open request: request_id, handle, birth_year, birth_month, age_band,
 *   age_check_result, requested_at, answer_by, attempts, has_proof, proof_expired.
 * Errors and logging: as before (staff_may('users', 'act'); each account shown is a sensitive read).
 */
create or replace function public.admin_manual_age_checks()
returns table (
  request_id uuid,
  handle text,
  birth_year integer,
  birth_month integer,
  age_band public.age_band,
  age_check_result public.age_check_result,
  requested_at timestamptz,
  answer_by date,
  attempts jsonb,
  has_proof boolean,
  proof_expired boolean
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  request record;
begin
  -- Step 1: owner, admin or moderator, in a staff session (architecture 1.8.3).
  if not public.staff_may('users', 'act') then
    raise exception 'Only staff who handle accounts may see manual age checks.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: each open request, the ones whose proof ran out first, then the oldest.
  for request in
    select manual_age_checks.id, manual_age_checks.user_id, manual_age_checks.created_at,
      manual_age_checks.proof_deleted_at, profiles.handle, profiles.birth_year, profiles.birth_month,
      profiles.age_check_result,
      exists (select 1 from public.age_proof_files
              where age_proof_files.manual_age_check_id = manual_age_checks.id) as holds_proof
    from public.manual_age_checks
    join public.profiles on profiles.id = manual_age_checks.user_id and profiles.deleted_at is null
    where manual_age_checks.status = 'open'
    order by (manual_age_checks.proof_deleted_at is not null) desc, manual_age_checks.created_at
  loop
    -- Seeing the year of birth is a sensitive read, logged per account.
    perform public.log_staff_action('sensitive_read.manual_age_check', 'manual_age_checks',
      request.id::text, request.user_id);
    request_id := request.id;
    handle := request.handle;
    birth_year := request.birth_year;
    birth_month := request.birth_month;
    age_band := public.age_band_from_birth(request.birth_year, request.birth_month, 'pending',
      (now() at time zone 'Europe/Bucharest')::date);
    age_check_result := request.age_check_result;
    requested_at := request.created_at;
    answer_by := public.working_days_after(request.created_at, 5);
    attempts := public.age_check_attempt_history(request.user_id);
    has_proof := request.holds_proof;
    proof_expired := request.proof_deleted_at is not null;
    return next;
  end loop;
end;
$$;

comment on function public.admin_manual_age_checks() is
  'Staff: the open manual age checks with the year of birth, attempts and proof state; each read logged (S1-E2-08b, DIDIT-1b).';
revoke execute on function public.admin_manual_age_checks() from public, anon;
grant execute on function public.admin_manual_age_checks() to authenticated;

/**
 * admin_manual_age_check: one manual age check for the record page (board S12).
 * Input: the request. Returns: { request_id, status, handle, birth_date, age, country_code,
 *   age_check_result, age_checked_at, age_check_method, requested_at, account_state, ticket_id,
 *   proof: { route, sent_at, deleted_at, guardian_confirmed, delete_by, files: [{ file_id, role,
 *   document_kind }] }, decision: { reason, decided_at }, earlier: [{ handle, status, decided_at }]
 *   (other checks decided in the last 7 days) }. Never the user ID, an email or a file name.
 * Errors: insufficient_privilege (hint not_allowed) without the Users area; no_data_found (hint
 *   not_found) for an unknown request.
 * Logging: opening the record is a sensitive read of the date of birth.
 */
create or replace function public.admin_manual_age_check(request_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  request public.manual_age_checks;
  person public.profiles;
begin
  -- Step 1: the Users area, and the request.
  if not public.staff_may('users', 'act') then
    raise exception 'Only staff who handle accounts may see manual age checks.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  select * into request from public.manual_age_checks where manual_age_checks.id = admin_manual_age_check.request_id;
  if not found then
    raise exception 'No such manual age check.' using errcode = 'no_data_found', hint = 'not_found';
  end if;
  select * into person from public.profiles where profiles.id = request.user_id;
  perform public.log_staff_action('sensitive_read.manual_age_check', 'manual_age_checks',
    request.id::text, request.user_id);
  -- Step 2: what staff need to decide, and nothing more (board S12).
  return jsonb_build_object(
    'request_id', request.id,
    'status', request.status,
    'handle', person.handle,
    'birth_date', person.birth_date,
    'age', case when person.birth_date is not null
                then extract(year from age((now() at time zone 'Europe/Bucharest')::date, person.birth_date))::integer end,
    'country_code', person.country_code,
    'age_check_result', person.age_check_result,
    'age_checked_at', person.age_checked_at,
    'age_check_method', person.age_check_method,
    'requested_at', request.created_at,
    'account_state', public.account_state(person.id),
    'ticket_id', public.open_age_check_ticket_of(person.id),
    'proof', jsonb_build_object(
      'route', request.proof_route,
      'sent_at', request.proof_sent_at,
      'deleted_at', request.proof_deleted_at,
      'guardian_confirmed', request.guardian_confirmed,
      'delete_by', case when request.proof_sent_at is not null and request.proof_deleted_at is null
                        then public.age_proof_delete_by(request.proof_sent_at) end,
      'files', coalesce((
        select jsonb_agg(jsonb_build_object('file_id', files.id, 'role', files.role,
                 'document_kind', files.document_kind) order by files.role desc)
        from public.age_proof_files as files
        where files.manual_age_check_id = request.id), '[]'::jsonb)),
    'decision', case when request.status <> 'open'
                     then jsonb_build_object('reason', request.decision_reason, 'decided_at', request.decided_at) end,
    'earlier', coalesce((
      select jsonb_agg(jsonb_build_object('handle', others.handle, 'status', others.status,
               'decided_at', others.decided_at) order by others.decided_at desc)
      from (select profiles.handle, checks.status, checks.decided_at
            from public.manual_age_checks as checks
            join public.profiles on profiles.id = checks.user_id
            where checks.status <> 'open' and checks.decided_at > now() - interval '7 days'
              and checks.id <> request.id
            order by checks.decided_at desc
            limit 10) as others), '[]'::jsonb));
end;
$$;

comment on function public.admin_manual_age_check(uuid) is
  'Staff: one manual age check with its proof for the record page; each read logged (DIDIT-1b, board S12).';
revoke execute on function public.admin_manual_age_check(uuid) from public, anon;
grant execute on function public.admin_manual_age_check(uuid) to authenticated;

/**
 * admin_open_age_proof: a proof file's name in the bucket, for a short signed address to view it;
 * each view is a sensitive read in the audit log (board S12: "The audit log records every view").
 * Input: the file's id. Returns: the file's name in age-proofs.
 * Errors: insufficient_privilege (hint not_allowed) without the Users area; check_violation (hint
 *   no_proof) for a file that is gone.
 */
create or replace function public.admin_open_age_proof(file_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  proof public.age_proof_files;
begin
  if not public.staff_may('users', 'act') then
    raise exception 'Only staff who handle accounts may open proof of age.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  select * into proof from public.age_proof_files where age_proof_files.id = admin_open_age_proof.file_id;
  if not found then
    raise exception 'There is no proof to open.' using errcode = 'check_violation', hint = 'no_proof';
  end if;
  perform public.log_staff_action('sensitive_read.age_proof_opened', 'age_proof_files', proof.id::text, proof.user_id);
  return proof.object_name;
end;
$$;

comment on function public.admin_open_age_proof(uuid) is
  'Staff: a proof-of-age file''s name for a short view; each view logged (DIDIT-1b, board S12).';
revoke execute on function public.admin_open_age_proof(uuid) from public, anon;
grant execute on function public.admin_open_age_proof(uuid) to authenticated;

/**
 * answer_age_check_ticket: after a decision, the automatic answer on the member's open age-check
 * ticket, from the canned replies staff can edit; a pass also solves the ticket. Internal.
 * Inputs: the member, the decision, the reason staff wrote and when the proof was deleted.
 */
create or replace function public.answer_age_check_ticket(
  person_id uuid,
  decision text,
  reason text,
  deleted_on timestamptz
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ticket public.support_tickets;
  reply public.support_canned_replies;
  body text;
  result_words text;
begin
  -- Step 1: the open age-check ticket, if the member has one.
  select * into ticket from public.support_tickets
  where support_tickets.id = public.open_age_check_ticket_of(person_id) for update;
  if not found then
    return;
  end if;
  -- Step 2: the canned reply in the ticket's language, filled in.
  select * into reply from public.support_canned_replies
  where support_canned_replies.id = case when decision = 'refused'
      then '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e02'::uuid else '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e01'::uuid end
    and support_canned_replies.deleted_at is null;
  if found then
    result_words := case when decision = 'passed_18' then '18+' else '13+' end;
    body := case when ticket.language = 'en' then reply.body_en else reply.body_ro end;
    body := replace(replace(replace(body, '{{result}}', result_words), '{{reason}}', coalesce(reason, '')),
      '{{deleted_on}}', to_char(coalesce(deleted_on, now()) at time zone 'Europe/Bucharest', 'YYYY-MM-DD'));
    -- Like every canned reply, it greets the member by {{name}}: the pen name they chose, or else
    -- @username, never a real name (Robert, 11 Dec 2026).
    body := replace(body, '{{name}}', coalesce((select coalesce(nullif(btrim(profiles.pen_name), ''), '@' || profiles.handle)
      from public.profiles where profiles.id = person_id), ''));
    insert into public.support_ticket_messages (ticket_id, kind, author_user_id, body, channel, is_automatic)
    values (ticket.id, 'staff_reply', null, body, 'in_app', true);
  end if;
  -- Step 3: a pass ends the ticket; a refusal leaves it waiting on the member.
  if decision <> 'refused' then
    update public.support_tickets set status = 'solved', solved_at = now(), last_message_at = now()
    where support_tickets.id = ticket.id;
    perform public.record_support_event(ticket.id, 'status', to_jsonb(ticket.status), to_jsonb('solved'::text));
  else
    update public.support_tickets set status = 'pending_on_user', last_message_at = now()
    where support_tickets.id = ticket.id;
  end if;
end;
$$;

comment on function public.answer_age_check_ticket(uuid, text, text, timestamptz) is
  'Internal: the automatic answer on a member''s age-check ticket after a manual decision (DIDIT-1b).';
revoke execute on function public.answer_age_check_ticket(uuid, text, text, timestamptz) from public, anon, authenticated;

/**
 * admin_decide_manual_age_check: as in S1-E2-08b, plus (DIDIT-1b) the proof: the decision is
 * refused while a proof file is still in Storage (the S12 screen deletes the files first, as the
 * Teacher badge does), the proof's rows go and its deletion date is kept, a waiting guardian link
 * stops working, and the member's age-check ticket gets the answer (closed on a pass).
 * Inputs: the request, the decision ('passed_13', 'passed_18' or 'refused') and the reason.
 * Returns: { outcome: 'ok', result }.
 * Errors: insufficient_privilege (hint not_allowed); check_violation (hint unknown_decision,
 *   reason_needed, not_open or proof_not_deleted).
 */
create or replace function public.admin_decide_manual_age_check(
  request_id uuid,
  decision text,
  reason text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  request public.manual_age_checks;
  before_result public.age_check_result;
  after_result public.age_check_result;
  clean_reason text := btrim(coalesce(reason, ''));
  deleted_on timestamptz;
begin
  -- Step 1: who may decide, and a decision with a reason (canvas 2.3, board S12).
  if not public.staff_may('users', 'act') then
    raise exception 'Only staff who handle accounts may decide manual age checks.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  if decision is null or decision not in ('passed_13', 'passed_18', 'refused') then
    raise exception 'Unknown decision.' using errcode = 'check_violation', hint = 'unknown_decision';
  end if;
  if char_length(clean_reason) not between 1 and 1000 then
    raise exception 'Write a reason (up to 1,000 characters).'
      using errcode = 'check_violation', hint = 'reason_needed';
  end if;
  -- Step 2: the request must still be open, and its proof files already deleted.
  select * into request from public.manual_age_checks
  where manual_age_checks.id = request_id and manual_age_checks.status = 'open'
  for update;
  if not found then
    raise exception 'This manual check is already decided.' using errcode = 'check_violation', hint = 'not_open';
  end if;
  if exists (select 1 from public.age_proof_files
             join storage.objects on objects.bucket_id = 'age-proofs' and objects.name = age_proof_files.object_name
             where age_proof_files.manual_age_check_id = request.id) then
    raise exception 'Delete the proof first.' using errcode = 'check_violation', hint = 'proof_not_deleted';
  end if;
  -- Step 3: the decision on the request, and the proof's rows go with their deletion date.
  deleted_on := case when request.proof_sent_at is null then null
                     else coalesce(request.proof_deleted_at, now()) end;
  perform public.drop_waiting_proof_files(request.id);
  update public.manual_age_checks
  set status = decision, decision_reason = clean_reason, decided_at = now(), proof_deleted_at = deleted_on
  where manual_age_checks.id = request.id;
  update public.age_proof_guardian_links set status = 'replaced'
  where age_proof_guardian_links.manual_age_check_id = request.id and age_proof_guardian_links.status = 'sent';
  -- Step 4: the result on the profile (a pass is stored as a manual check).
  select age_check_result into before_result from public.profiles where profiles.id = request.user_id;
  after_result := public.manual_decision_result(decision, before_result);
  if decision <> 'refused' then
    update public.profiles
    set age_check_result = after_result, age_checked_at = now(), age_check_method = 'manual'
    where profiles.id = request.user_id;
  end if;
  -- Step 5: the audit log, the ticket's answer and the member's notification.
  perform public.log_staff_action('manual_age_check.decided', 'manual_age_checks', request.id::text,
    request.user_id, clean_reason, jsonb_build_object('age_check_result', before_result),
    jsonb_build_object('age_check_result', after_result, 'decision', decision,
      'proof_route', request.proof_route));
  perform public.answer_age_check_ticket(request.user_id, decision, clean_reason, deleted_on);
  perform public.notify(request.user_id, 'age_check_decided', null, '{}'::jsonb);
  return jsonb_build_object('outcome', 'ok', 'result', after_result);
end;
$$;

comment on function public.admin_decide_manual_age_check(uuid, text, text) is
  'Staff: decides one manual age check once its proof is deleted; logged, the ticket answered and the person told (S1-E2-08b, DIDIT-1b).';
revoke execute on function public.admin_decide_manual_age_check(uuid, text, text) from public, anon;
grant execute on function public.admin_decide_manual_age_check(uuid, text, text) to authenticated;

/* ---------- 9. Nothing is kept longer than 30 days ---------- */

/**
 * purge_old_age_proofs: nightly. Forgets proof files older than age_proof_keep_days (30) on a check
 * nobody decided yet (the check moves to the top of the queue), every proof of a deleted account,
 * and guardian links 30 days after they ended. The storage sweep then deletes the files.
 * Returns: how many files were forgotten. Who calls it: pg_cron (purge-old-age-proofs).
 */
create or replace function public.purge_old_age_proofs()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  forgotten integer;
  keep_days integer := public.keep_setting('age_proof_keep_days', 30);
begin
  -- Step 1: files past their time, or of an account that was deleted.
  with old_checks as (
    update public.manual_age_checks set proof_deleted_at = now()
    where manual_age_checks.proof_deleted_at is null and manual_age_checks.proof_sent_at is not null
      and (manual_age_checks.proof_sent_at < now() - make_interval(days => keep_days)
           or exists (select 1 from public.profiles
                      where profiles.id = manual_age_checks.user_id and profiles.deleted_at is not null))
    returning manual_age_checks.id
  ), gone as (
    delete from public.age_proof_files
    where age_proof_files.manual_age_check_id in (select id from old_checks)
       or age_proof_files.created_at < now() - make_interval(days => keep_days)
    returning 1
  )
  select count(*)::integer into forgotten from gone;
  -- Step 2: links 30 days after they were used, declined, replaced or ran out.
  delete from public.age_proof_guardian_links
  where greatest(age_proof_guardian_links.expires_at,
                 coalesce(age_proof_guardian_links.answered_at, age_proof_guardian_links.expires_at))
        < now() - make_interval(days => keep_days)
     or (age_proof_guardian_links.status in ('used', 'declined', 'replaced')
         and age_proof_guardian_links.updated_at < now() - make_interval(days => keep_days));
  return forgotten;
end;
$$;

comment on function public.purge_old_age_proofs() is
  'Nightly: forgets proof-of-age files older than 30 days and old guardian links; the sweep deletes the files (DIDIT-1b).';
revoke execute on function public.purge_old_age_proofs() from public, anon, authenticated;

select cron.schedule('purge-old-age-proofs', '23 3 * * *', 'select public.purge_old_age_proofs()');

/**
 * storage_files_to_sweep: as in NEWLOOK-13b (link cards), plus (DIDIT-1b) any proof-of-age file
 * that no row of age_proof_files points at, one hour after it was uploaded (an upload in progress
 * is never caught, and nothing waits 24 hours).
 */
create or replace function public.storage_files_to_sweep(max_files integer default 500)
returns table (bucket_id text, name text)
language sql
stable
security definer
set search_path = ''
as $$
  select objects.bucket_id, objects.name from storage.objects
  where (
      objects.created_at < now() - make_interval(hours => public.keep_setting('storage_sweep_grace_hours', 24))
      and (
        (objects.bucket_id in ('covers', 'avatars', 'chapter-images', 'atlas-images')
          and not exists (select 1 from public.picture_checks
                          where picture_checks.bucket = objects.bucket_id
                            and picture_checks.path = objects.name))
        or (objects.bucket_id = 'exports'
          and not exists (select 1 from public.exports
                          where exports.file_name = objects.name
                            and (exports.state = 'building'
                                 or (exports.state = 'ready' and exports.expires_at > now()))))
        or (objects.bucket_id = 'teacher-proofs'
          and not exists (select 1 from public.teacher_checks
                          where teacher_checks.proof_path = objects.name
                            and teacher_checks.decided_at is null))
        -- NEWLOOK-13b: a card file no card shows, past its 30 days if it was replaced.
        or (objects.bucket_id = 'link-cards'
          and not exists (select 1 from public.link_cards where link_cards.file_path = objects.name)
          and not exists (select 1 from public.link_cards
                          where link_cards.previous_file_path = objects.name
                            and link_cards.replaced_at > now() - make_interval(
                              days => public.keep_setting('link_card_keep_days', 30))))))
    -- A proof of age that no check holds goes after one hour (DIDIT-1b).
    or (objects.bucket_id = 'age-proofs'
        and objects.created_at < now() - interval '1 hour'
        and not exists (select 1 from public.age_proof_files
                        where age_proof_files.object_name = objects.name))
    -- A suspected abuse image goes at once, whatever its age (ADMIN-2e2b).
    or exists (select 1 from public.picture_checks
               join public.abuse_image_evidence on abuse_image_evidence.picture_id = picture_checks.id
               where picture_checks.bucket = objects.bucket_id and picture_checks.path = objects.name)
  order by objects.created_at
  limit least(greatest(max_files, 1), 1000);
$$;

/* ---------- 10. Download my data and Delete my account know the two new tables ---------- */

/**
 * data_export_tables and account_deletion_rules, re-created with the two proof-of-age tables
 * (tests 210 and 211 fail when a user_content or user_action table is missing from either). The
 * files aren't exported: a proof document lives only until staff decide, and only the result is
 * kept. Deleting an account deletes both tables' rows; the sweep then removes the files.
 * Everything else in both lists is unchanged from 20270205101021 (the latest copy, with A16's
 * member_hints).
 */
CREATE OR REPLACE FUNCTION public.data_export_tables()
 RETURNS TABLE(table_name text, is_included boolean, why_left_out text)
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $$
  values
    ('account_deletions', true, null),
    ('account_last_used', true, null),
    ('age_check_attempts', true, null),
    ('age_check_sessions', false, 'a short-lived link to a Yoti session, deleted once the result is stored; the result is in the account part'),
    ('age_proof_files', false, 'a proof-of-age document is deleted as soon as staff decide; only the result is kept, and it is in the account part'),
    ('age_proof_guardian_links', false, 'holds a parent''s or guardian''s email and a link token, not the member''s own data; deleted with the account'),
    ('appeals', true, null),
    ('blocks', true, null),
    ('canva_connections', false, 'holds the keys to the person''s own Canva account, which must never leave the server'),
    ('certificates', true, null),
    ('chapter_embeds', true, null),
    ('chapter_likes', true, null),
    ('chapter_moves', true, null),
    ('chapter_plan_characters', true, null),
    ('chapter_plans', true, null),
    ('chapter_revisions', true, null),
    ('chapter_scenes', true, null),
    ('chapters', true, null),
    ('class_chapter_opens', true, null),
    ('class_competition_criteria', true, null),
    ('class_competition_entrants', true, null),
    ('class_competition_results', true, null),
    ('class_competition_scores', true, null),
    ('class_competitions', true, null),
    ('class_criteria_templates', true, null),
    ('class_point_gifts', true, null),
    ('class_teacher_points', true, null),
    ('comment_downvotes', true, null),
    ('comment_reactions', true, null),
    ('comments', true, null),
    ('customisation_change_requests', true, null),
    ('consents', true, null),
    ('conversation_members', true, null),
    ('contest_entries', true, null),
    ('conversations', true, null),
    ('email_outbox', false, 'copies of notifications waiting to be emailed; the notifications themselves are included'),
    ('email_unsubscribe_keys', false, 'a secret key for the one-click unsubscribe link'),
    ('finished_thanks', true, null),
    ('follows_series', true, null),
    ('follows_stories', true, null),
    ('follows_users', true, null),
    ('forum_post_revisions', true, null),
    ('forum_posts', true, null),
    ('forum_read_marks', true, null),
    ('forum_post_votes', true, null),
    ('forum_thread_follows', true, null),
    ('forum_thread_reads', true, null),
    ('forum_threads', true, null),
    ('home_comment_picks', true, null),
    ('identity_link_requests', false, 'a ten-minute step while connecting a way to log in; the ways to log in are in the account part'),
    ('invites', true, null),
    ('landing_page_reminders', true, null),
    ('learning_path_progress', true, null),
    ('library_entries', true, null),
    ('live_session_reminders', true, null),
    ('manual_age_checks', true, null),
    ('member_hints', true, null),
    ('member_last_active', true, null),
    ('messages', true, null),
    ('moderator_mail_messages', true, null),
    ('moderator_mail_threads', true, null),
    ('notification_email_settings', true, null),
    ('notifications', true, null),
    ('parental_consents', true, null),
    ('picture_checks', true, null),
    ('quote_cards', true, null),
    ('rate_limit_events', false, 'a security counter kept for two days'),
    ('reading_goals', true, null),
    ('reading_habits', true, null),
    ('reading_list_stories', true, null),
    ('reading_lists', true, null),
    ('reading_minutes', true, null),
    ('reading_positions', true, null),
    ('reading_preferences', true, null),
    ('reading_settings', true, null),
    ('remembered_places', true, null),
    ('report_detail_requests', true, null),
    ('reports', true, null),
    ('space_join_notes', true, null),
    ('space_members', true, null),
    ('space_moderation_log', true, null),
    ('space_blocks', true, null),
    ('spaces', true, null),
    ('statements_of_reasons', true, null),
    ('stories', true, null),
    ('story_archives', false, 'the stories of a closed account, kept for their writer; a person who brings them back gets them as their own stories'),
    ('story_bible_entries', true, null),
    ('story_bible_sections', true, null),
    ('story_character_fields', true, null),
    ('story_character_relationships', true, null),
    ('story_characters', true, null),
    ('story_events', true, null),
    ('story_ideas', true, null),
    ('story_likes', true, null),
    ('story_marketing', true, null),
    ('story_plan_acts', true, null),
    ('story_plans', true, null),
    ('story_series', true, null),
    ('story_series_stories', true, null),
    ('story_series_item_uses', true, null),
    ('story_tags', true, null),
    ('teacher_checks', true, null),
    ('topic_follows', true, null),
    ('username_approvals', false, 'a moderator''s note that a name was refused by mistake; the name itself is in the profile'),
    ('waitlist_entries', true, null),
    ('writer_spotlights', true, null),
    ('writing_days', true, null),
    ('writing_habits', true, null),
    ('writer_ranks', false, 'worked out from the person''s published chapters, which are in the export; the rank itself shows on the profile');
$$
;

CREATE OR REPLACE FUNCTION public.account_deletion_rules()
 RETURNS TABLE(table_name text, action text, step integer, why text)
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $$
  values
    ('account_deletions', 'kept', 0, 'the record that the account was deleted, with no personal data in it'),
    ('account_last_used', 'delete', 1, null),
    ('age_check_attempts', 'delete', 1, null),
    ('age_check_sessions', 'delete', 1, null),
    ('age_proof_files', 'delete', 1, 'the files themselves leave Storage through the sweep (storage_files_to_sweep())'),
    ('age_proof_guardian_links', 'delete', 1, null),
    ('appeals', 'kept', 0, 'a moderation record, kept as long as its statement of reasons and case (docs/retention.md)'),
    ('blocks', 'own_step', 0, 'deleted both ways: who the person blocked and who blocked them'),
    ('canva_connections', 'delete', 1, null),
    ('certificates', 'delete', 1, null),
    ('chapter_embeds', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_likes', 'delete', 1, null),
    ('chapter_moves', 'delete', 1, null),
    ('chapter_plan_characters', 'delete', 1, null),
    ('chapter_plans', 'delete', 2, null),
    ('chapter_revisions', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_scenes', 'delete', 1, null),
    ('chapters', 'own_step', 0, 'deleted unless under an open case'),
    ('class_chapter_opens', 'delete', 1, null),
    ('class_competition_criteria', 'delete', 2, null),
    ('class_competition_entrants', 'delete', 1, null),
    ('class_competition_results', 'delete', 1, null),
    ('class_competition_scores', 'delete', 1, null),
    ('class_competitions', 'delete', 3, null),
    ('class_criteria_templates', 'delete', 1, null),
    ('class_point_gifts', 'delete', 1, null),
    ('class_teacher_points', 'delete', 1, null),
    ('comment_downvotes', 'delete', 1, null),
    ('comment_reactions', 'delete', 1, null),
    ('comments', 'own_step', 0, 'deleted unless under an open case; one with replies keeps its place, with its words erased'),
    ('customisation_change_requests', 'delete', 1, null),
    ('consents', 'kept', 0, 'proof of what the person agreed to (GDPR art. 7(1)); how long after deletion is OPEN for the lawyer'),
    ('conversation_members', 'own_step', 0, 'marked deleted for the person, so the chat goes once the other person deletes it too'),
    ('contest_entries', 'delete', 1, null),
    ('conversations', 'kept', 0, 'the other person''s chat; removed by the chat clean-up once they delete it (S1-E9-04)'),
    ('email_outbox', 'delete', 1, null),
    ('email_unsubscribe_keys', 'delete', 1, null),
    ('exports', 'delete', 1, null),
    ('finished_thanks', 'delete', 1, null),
    ('follows_series', 'delete', 1, null),
    ('follows_stories', 'delete', 1, null),
    ('follows_users', 'own_step', 0, 'deleted both ways: whom the person followed and who followed them'),
    ('forum_post_revisions', 'own_step', 0, 'deleted with the account''s posts, unless a case holds the post'),
    ('forum_posts', 'own_step', 0, 'words erased unless under an open case; the post keeps its number as a "Post deleted" marker so the thread''s numbering stays'),
    ('forum_read_marks', 'delete', 1, null),
    ('forum_post_votes', 'delete', 1, null),
    ('forum_thread_follows', 'delete', 1, null),
    ('forum_thread_reads', 'delete', 1, null),
    ('forum_threads', 'own_step', 0, 'deleted when nobody else posted in it; otherwise kept for the other people''s replies, its starter shown as a deleted account'),
    ('home_comment_picks', 'delete', 1, null),
    ('identity_link_requests', 'delete', 1, null),
    ('invites', 'kept', 0, 'invites staff made; purged 90 days after they expire (docs/retention.md)'),
    ('landing_page_reminders', 'delete', 1, null),
    ('learning_path_progress', 'delete', 1, null),
    ('library_entries', 'delete', 1, null),
    ('live_session_reminders', 'delete', 1, null),
    ('manual_age_checks', 'delete', 1, null),
    ('member_hints', 'delete', 1, null),
    ('member_last_active', 'delete', 1, null),
    ('messages', 'own_step', 0, 'the person''s own messages are deleted, unless reported and still held (S1-E9-02)'),
    ('moderator_mail_messages', 'kept', 0, 'a moderation record, purged a year after the thread was last updated (docs/retention.md)'),
    ('moderator_mail_threads', 'kept', 0, 'a moderation record, purged a year after it was last updated (docs/retention.md)'),
    ('notification_email_settings', 'delete', 1, null),
    ('notifications', 'delete', 1, null),
    ('parental_consents', 'delete', 1, null),
    ('picture_checks', 'own_step', 0, 'deleted unless a case or an authority''s order keeps the picture'),
    ('quote_cards', 'delete', 1, null),
    ('rate_limit_events', 'delete', 1, null),
    ('reading_goals', 'delete', 1, null),
    ('reading_habits', 'delete', 1, null),
    ('reading_list_stories', 'delete', 1, null),
    ('reading_lists', 'delete', 2, null),
    ('reading_minutes', 'delete', 1, null),
    ('reading_positions', 'delete', 1, null),
    ('reading_preferences', 'delete', 1, null),
    ('reading_settings', 'delete', 1, null),
    ('remembered_places', 'delete', 1, null),
    ('report_detail_requests', 'kept', 0, 'part of a report, kept as long as the report and its case (docs/retention.md)'),
    ('reports', 'kept', 0, 'a moderation record, kept as long as its case (docs/retention.md, OPEN)'),
    ('space_join_notes', 'delete', 1, null),
    ('space_members', 'delete', 1, null),
    ('space_blocks', 'kept', 0, 'keeps the space safe after the moderator who blocked leaves, shown as a deleted account; deleted with the space or with the blocked account'),
    ('space_moderation_log', 'kept', 0, 'a record of moderation in the space, kept while the space exists, the moderator shown as a deleted account'),
    ('spaces', 'kept', 0, 'the space stays for its members, its owner shown as a deleted account (a question for Robert, FORUMS-2a)'),
    ('statements_of_reasons', 'kept', 0, 'a moderation record, kept 6 months after the decision and as long as its case (DSA art. 17)'),
    ('stories', 'own_step', 0, 'deleted unless the story or one of its chapters is under an open case'),
    ('story_archives', 'kept', 0, 'the archive of an unused account''s stories, kept story_archive_years so the writer can bring them back (ARCHIVE-1)'),
    ('story_bible_entries', 'delete', 1, null),
    ('story_bible_sections', 'delete', 2, null),
    ('story_character_fields', 'delete', 1, null),
    ('story_character_relationships', 'delete', 1, null),
    ('story_characters', 'delete', 2, null),
    ('story_events', 'delete', 1, null),
    ('story_ideas', 'delete', 1, null),
    ('story_likes', 'delete', 1, null),
    ('story_marketing', 'delete', 1, null),
    ('story_plan_acts', 'delete', 2, null),
    ('story_plans', 'delete', 3, null),
    ('story_series', 'delete', 2, null),
    ('story_series_stories', 'delete', 1, null),
    ('story_series_item_uses', 'delete', 1, null),
    ('story_tags', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('teacher_checks', 'delete', 1, null),
    ('topic_follows', 'delete', 1, null),
    ('username_approvals', 'delete', 1, null),
    ('waitlist_entries', 'delete', 1, null),
    ('writer_ranks', 'delete', 1, null),
    ('writer_spotlights', 'delete', 1, null),
    ('writing_days', 'delete', 1, null),
    ('writing_habits', 'delete', 1, null);
$$
;
