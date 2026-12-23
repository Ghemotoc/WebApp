-- S1-E13-09: every picture a member uploads goes with their account.
--
-- What it does: storage_files_to_sweep() (S1-E13-04) also lists files in three buckets it left out:
-- `quote-card-pictures` (the reader's own quote card background, GAPS-7), `signature-pictures`
-- (forum signatures, S1-E8-08) and `space-banners` (a space's banner and logo and a certificate's
-- crest, FORUMS-2c). When an account is deleted its picture_checks rows go, but the files stayed
-- with no end date, while the Privacy notice says that pictures go within 30 days (Vera, PRIVACY,
-- night check of 23 Dec 2026, story D; the other two buckets had the same gap).
-- What stays: a file whose picture_checks row is still there, so a picture in use, held for a case
-- or kept for an authority. Nothing can show a picture without its row, in any of these buckets.
-- Who calls it: the storage-sweep Edge Function, every night (run_storage_sweep()).

/**
 * storage_files_to_sweep: the Storage files that no row points at any more.
 * Input: max_files (1 to 1000). Returns: the bucket and name of each, oldest first.
 * Errors: insufficient_privilege for anyone but the service role.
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
        (objects.bucket_id in ('covers', 'avatars', 'chapter-images', 'atlas-images',
                               'quote-card-pictures', 'signature-pictures', 'space-banners')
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

revoke execute on function public.storage_files_to_sweep(integer) from public, anon, authenticated;
grant execute on function public.storage_files_to_sweep(integer) to service_role;
