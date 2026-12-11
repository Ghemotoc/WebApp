/*
 * CERT-1: class certificates print the pen name, or the @username without one; the database
 * never keeps a real name (Robert, 11 Dec 2026, 14:11 UTC; DESIGN canvas Version 55, boards
 * G14 to G17, E04 and J13).
 *
 * Before: a pupil could type a real name that their class certificate printed
 * (certificates.printed_name, set_certificate_printed_name()), deleted 30 days after the class
 * was archived (certificate_name_deleted_on(), purge_class_certificate_names(), run nightly by
 * run_retention_jobs()).
 * Now: "the teacher can export the diplomas with real names, but pupils only get it with their
 * pen name (which can be real name if they so choose) or username". The teacher types real names
 * on the class's Certificates page; they live only in that open page and in the PDFs the browser
 * saves, never in a request to us (CERT-1; board G14 "Export with real names").
 *
 * What this migration does:
 * 1. A helper, certificate_shown_name(), the name every certificate prints and the public check
 *    shows: the pen name, or '@' plus the username.
 * 2. my_certificates() drops printed_name and name_deleted_on; pen_name is now the shown name.
 * 3. class_certificates() adds what the teacher's export draws (each certificate's ID, class,
 *    school, teacher, signatory and crest, and the pupil's shown name and @username).
 * 4. verify_certificate() adds shown_name (board G17: "Given to @lia.writes with Class 9B …").
 * 5. run_retention_jobs() loses purge_class_certificate_names; the printed-name functions and
 *    the column go.
 *
 * Who calls it: Supabase applies it with the other migrations. What it calls: nothing outside
 * this file. Tests: supabase/tests/database/236, 268, 378, 417 and 504.
 */

/* ---------- 1. The name a certificate shows ---------- */

/**
 * certificate_shown_name: the name a certificate prints and the public check shows: the pupil's
 * pen name, or '@' plus their username when they have none (Robert, 11 Dec 2026, 11:54 and
 * 14:11 UTC: members are called by pen name, else @username, never by a real name).
 * Input: target, one certificate.
 * Returns: the name, or null when the account is gone.
 * Errors: none.
 * Where it fits: my_certificates(), class_certificates() and verify_certificate().
 */
create or replace function public.certificate_shown_name(target public.certificates)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(nullif(btrim(profiles.pen_name), ''), '@' || profiles.handle)
  from public.profiles where profiles.id = target.user_id;
$$;

comment on function public.certificate_shown_name(public.certificates) is
  'Internal: the name a certificate prints and its check shows: the pen name, or @username without one (CERT-1).';
revoke execute on function public.certificate_shown_name(public.certificates) from public, anon, authenticated;

/* ---------- 2. The pupil's own certificates ---------- */

/**
 * my_certificates: the caller's own certificates, newest first, with the look saved at signing
 * (G13a), seal and crest (G13b). pen_name is the name the sheet prints: the pen name, or the
 * @username without one; no real name is kept (CERT-1).
 * Returns: a JSON list.
 * Errors: insufficient_privilege when signed out.
 * Where it fits: My certificates and the certificate page.
 */
create or replace function public.my_certificates()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  -- Step 1: only a signed-in person has certificates.
  if caller_id is null then
    raise exception 'Log in to see your certificates.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: their own certificates, class and contest alike, each with the name it prints.
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', certificates.id, 'code', certificates.code,
             'programme_name', certificates.programme_name, 'result', certificates.result,
             'class_name', certificates.class_name, 'school_name', certificates.school_name,
             'teacher_name', certificates.teacher_name, 'signed_at', certificates.signed_at,
             'is_revoked', certificates.revoked_at is not null,
             'pen_name', public.certificate_shown_name(certificates),
             'signatory_name', (select settings.value #>> '{}' from public.settings
                                where settings.key = 'certificate_signatory_name'),
             'is_contest', certificates.contest_id is not null,
             'contest_name', (select jsonb_build_object('ro', contests.name_ro, 'en', contests.name_en)
                              from public.contests where contests.id = certificates.contest_id),
             'look_colour', certificates.look_colour, 'look_pattern', certificates.look_pattern,
             'look_seal', certificates.look_seal, 'look_crest_colours', certificates.look_crest_colours,
             'crest', public.certificate_crest_json(certificates))
           order by certificates.signed_at desc)
    from public.certificates
    where certificates.user_id = caller_id), '[]'::jsonb);
end;
$$;

/* ---------- 3. The teacher's list, with what the export draws ---------- */

/**
 * class_certificates: a class's certificates for its teacher, with each one's look (G13a) and
 * seal (G13b), and since CERT-1 everything the "Export with real names" sheets draw: the
 * certificate's ID, class, school, teacher, signatory and crest, and the pupil's shown name
 * (pen name or @username) and @username. The real names the teacher types never come here.
 * Input: slug, the class's address.
 * Returns: a JSON list, newest first.
 * Errors: as space_for_power() (not the class's teacher or co-teacher with settings).
 * Where it fits: the teacher's Certificates page (board G14).
 */
create or replace function public.class_certificates(slug text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  space public.spaces := public.space_for_power(slug, 'settings');
begin
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', certificates.id,
             'student', public.forum_person_json(certificates.user_id),
             'handle', (select profiles.handle from public.profiles where profiles.id = certificates.user_id),
             'shown_name', public.certificate_shown_name(certificates),
             'programme_name', certificates.programme_name, 'result', certificates.result,
             'class_name', certificates.class_name, 'school_name', certificates.school_name,
             'teacher_name', certificates.teacher_name,
             'signatory_name', (select settings.value #>> '{}' from public.settings
                                where settings.key = 'certificate_signatory_name'),
             'code', certificates.code, 'signed_at', certificates.signed_at,
             'is_revoked', certificates.revoked_at is not null,
             'look_colour', certificates.look_colour, 'look_pattern', certificates.look_pattern,
             'look_seal', certificates.look_seal, 'look_crest_colours', certificates.look_crest_colours,
             'crest', public.certificate_crest_json(certificates))
           order by certificates.signed_at desc, certificates.programme_name)
    from public.certificates where certificates.space_id = space.id), '[]'::jsonb);
end;
$$;

/* ---------- 4. The public check (G17) ---------- */

/**
 * verify_certificate: anyone checks a certificate's code (S1-E8-12; BOOKS-8c, user story 8.17).
 * Input: code, as typed: case and spaces don't matter.
 * Returns: JSON {status} with 'valid', 'revoked', 'retired' or 'unknown'. A known certificate adds
 *   programme_name, result, school_name, class_name, teacher_name, is_contest, signed_at,
 *   revoked_at (null unless revoked) and, since CERT-1, shown_name: the pen name or @username
 *   it prints (board G17 V55); never a real name.
 * Errors: none.
 * Flow: VerifyCertificatePage → useCertificateCheck → here.
 */
create or replace function public.verify_certificate(code text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  clean_code text := public.clean_certificate_code(code);
  target public.certificates;
begin
  -- Step 1: a certificate with this code: what it says, who it was given to and who signed it.
  select * into target from public.certificates where certificates.code = clean_code;
  if target.id is not null then
    return jsonb_build_object('status', public.certificate_status(target),
      'programme_name', target.programme_name, 'result', target.result,
      'school_name', target.school_name, 'class_name', target.class_name,
      'teacher_name', target.teacher_name, 'is_contest', target.contest_id is not null,
      'shown_name', public.certificate_shown_name(target),
      'signed_at', target.signed_at, 'revoked_at', target.revoked_at);
  end if;
  -- Step 2: a deleted certificate's code, kept so it never says "unknown" by mistake.
  if exists (select 1 from public.retired_certificate_codes where retired_certificate_codes.code = clean_code) then
    return jsonb_build_object('status', 'retired');
  end if;
  return jsonb_build_object('status', 'unknown');
end;
$$;

comment on function public.verify_certificate(text) is
  'Public: whether a certificate code is valid, revoked or no longer available, with the programme, result, class, school, teacher, dates and the pen name or @username it prints; never a real name (S1-E8-12; BOOKS-8c; CERT-1).';

/* ---------- 5. No real name left to keep or purge ---------- */

/**
 * run_retention_jobs: as in S1-E11-42, without purge_class_certificate_names: certificates keep
 * no real name to delete since CERT-1.
 *
 * Inputs: none.
 * Returns: how many rows all the clean-ups removed.
 * Errors: none of its own; a failing clean-up stops the run so the failure is seen.
 * Where it fits: the nightly pg_cron job run-retention-jobs.
 */
create or replace function public.run_retention_jobs()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  job_name text;
  removed_count integer;
  total_removed integer := 0;
begin
  -- Accounts first, so their exports and pictures are caught by the purges after them.
  foreach job_name in array array[
    'purge_unconfirmed_accounts', 'purge_expired_exports', 'purge_deleted_pictures',
    'purge_old_staff_records', 'purge_old_audit_log', 'fold_old_daily_totals',
    'purge_abuse_image_evidence', 'blank_old_scrambled_ips',
    'purge_old_reading_minutes', 'purge_class_points',
    'purge_old_staff_recent_records']
  loop
    execute format('select public.%I()', job_name) into removed_count;
    perform public.record_retention_run(job_name, removed_count);
    total_removed := total_removed + removed_count;
  end loop;
  return total_removed;
end;
$$;

-- The functions that wrote, dated and purged a printed real name, then the column itself.
drop function public.set_certificate_printed_name(uuid, text);
drop function public.purge_class_certificate_names();
drop function public.certificate_name_deleted_on(public.certificates);
alter table public.certificates drop column printed_name;
