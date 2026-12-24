-- The inside notes of the safety contacts are for staff only (S1-E10-35; SECURITY, 23 Dec 2026).
--
-- Everyone may read the safety contacts, signed out included. Each row also holds the note staff wrote about
-- it, how sure they are of it, and the username of the staff member who checked it. No member page shows
-- those three, so members and visitors no longer read them (GDPR art. 5(1)(c) and 25). It finishes what
-- S1-E10-32 began, which closed the staff member's ID in the same table.
--
-- Staff › Safety contacts still shows all three, through admin_safety_contact_list(), which checks the
-- staff area. Every other reader already names other columns (safetyContacts.ts, safety_contacts_for()).


/**
 * admin_safety_contact_list: every safety contact with its inside notes, in the order the page shows.
 *
 * Who calls it: Staff › Safety contacts (src/features/safety/api/staffSafetyContacts.ts).
 * Returns: one row a contact, by country, kind and position.
 * Errors: insufficient_privilege for anyone without the safety contacts area.
 */
create or replace function public.admin_safety_contact_list()
returns table (id uuid, country_code text, kind public.safety_contact_kind, "position" integer, label text,
  phone_number text, link text, opening_hours text, opening_hours_ro text, note text, confidence text,
  last_checked_on date, checked_by text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.staff_may('safety_contacts', 'view') then
    raise exception 'Only staff can see the notes on safety contacts.' using errcode = 'insufficient_privilege';
  end if;
  return query
    select contacts.id, contacts.country_code, contacts.kind, contacts.position, contacts.label,
      contacts.phone_number, contacts.link, contacts.opening_hours, contacts.opening_hours_ro, contacts.note,
      contacts.confidence, contacts.last_checked_on, contacts.checked_by
    from public.safety_contacts as contacts
    order by contacts.country_code, contacts.kind, contacts.position;
end;
$$;
comment on function public.admin_safety_contact_list() is
  'Every safety contact with its note, confidence and who checked it, for staff with that area (S1-E10-35).';
revoke execute on function public.admin_safety_contact_list() from public, anon;
grant execute on function public.admin_safety_contact_list() to authenticated;


-- The columns a visitor and a member read: the ones the public block and the report pages show.
revoke select on public.safety_contacts from anon, authenticated;
grant select (id, country_code, kind, position, label, phone_number, link, opening_hours, last_checked_on,
              created_at, updated_at, opening_hours_ro)
  on public.safety_contacts to anon, authenticated;
