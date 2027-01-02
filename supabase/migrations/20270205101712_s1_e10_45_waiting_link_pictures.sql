/*
 * S1-E10-45: how many link picture files wait to be deleted (Nora, SAFETY, 1 Jan 2027).
 *
 * When a cover is hidden, removed or changed, the link pictures that show it are deleted, and the
 * worker tries again every two minutes (S1-E18-61). This function gives safeguarding staff one
 * number for Today: the files that have waited for more than 30 minutes. It adds no table and
 * changes no rule about who sees the files' names.
 * Who calls it: WaitingLinkPictures on the staff page Today. Database test 766.
 */

/**
 * admin_waiting_link_pictures: counts the link picture files that should be gone by now.
 * Input: nothing. Returns: how many have waited for more than 30 minutes, 0 when none has.
 * Errors: insufficient_privilege without the safeguarding permission in a staff session.
 * It gives the number only: never a file's name, a story or a picture (S1-E10-45).
 */
create function public.admin_waiting_link_pictures()
returns integer
language plpgsql stable security definer
set search_path to ''
as $$
begin
  -- Step 1: the database decides who may know the number, never the page (architecture 1.8.1).
  if not public.staff_may('safeguarding', 'view') then
    raise exception 'Only safeguarding staff can see this.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the worker tries every two minutes, so a file that waits for 30 needs a person.
  return (select count(*)::integer from public.link_card_files_to_delete
          where link_card_files_to_delete.created_at < now() - interval '30 minutes');
end;
$$;
comment on function public.admin_waiting_link_pictures() is
  'Safeguarding staff: how many link picture files have waited for more than 30 minutes to be deleted (S1-E10-45).';
revoke execute on function public.admin_waiting_link_pictures() from public, anon;
grant execute on function public.admin_waiting_link_pictures() to authenticated;
