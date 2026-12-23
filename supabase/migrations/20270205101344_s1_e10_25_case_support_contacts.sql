-- S1-E10-25: a safeguarding case never shows Romania's numbers for a person in another country.
--
-- What it does: replaces admin_case_support_contacts() (S1-E10-10). A country with no helpline or
-- emergency number of its own, and a person whose country isn't known, now get the two
-- international directories (country code ZZ, S1-E10-13a) instead of Romania's contacts, which a
-- child abroad can't call (Nora, SAFETY, night check of 23 Dec 2026, story D).
-- Who calls it: the case page's safeguarding panel (src/features/moderation/).

/**
 * admin_case_support_contacts: the safety contacts a safeguarding moderator needs for the person
 * in the case: the child helpline, the emergency number, the youth crisis line and the police's
 * online child safety page of the person's country, or the two international directories.
 * Input: the case's ID. Returns: {country_code (the person's own, null when not known),
 *   is_fallback (true when these are the directories), contacts: [{kind, label, phone_number,
 *   link, opening_hours, note}]}. The page says "Find the local emergency number" when no
 *   emergency number is among them.
 * Errors: insufficient_privilege unless the caller may see the case.
 */
create or replace function public.admin_case_support_contacts(target_case_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases;
  person_country text;
  shown_country text;
  -- The contacts that help a young person in danger.
  wanted_kinds text[] := array['child_helpline', 'emergency', 'crisis_youth', 'police_online_child'];
begin
  select * into target from public.cases where id = target_case_id;
  if target.id is null or not public.may_see_case(target.is_safeguarding) then
    raise exception 'You can''t see this case.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: the person's country, or null when the account has none.
  select nullif(btrim(profiles.country_code), '') into person_country
  from public.profiles where profiles.id = target.user_id;
  shown_country := person_country;
  -- Step 2: with no contact of these kinds there, the international directories (ZZ), and the gap
  -- is counted for staff when we know the country.
  if not exists (
    select 1 from public.safety_contacts
    where safety_contacts.country_code = person_country and safety_contacts.kind::text = any (wanted_kinds)
  ) then
    if person_country is not null then
      perform public.note_safety_contact_gap(person_country);
    end if;
    shown_country := 'ZZ';
    -- INHOPE, the second directory, is where to report child sexual abuse material.
    wanted_kinds := array['child_helpline', 'csam_hotline'];
  end if;
  -- Step 3: the contacts, in the order of the list.
  return jsonb_build_object(
    'country_code', person_country,
    'is_fallback', shown_country = 'ZZ',
    'contacts', coalesce((
      select jsonb_agg(jsonb_build_object('kind', safety_contacts.kind, 'label', safety_contacts.label,
          'phone_number', safety_contacts.phone_number, 'link', safety_contacts.link,
          'opening_hours', safety_contacts.opening_hours, 'note', safety_contacts.note)
        order by safety_contacts.kind, safety_contacts.position)
      from public.safety_contacts
      where safety_contacts.country_code = shown_country
        and safety_contacts.kind::text = any (wanted_kinds)), '[]'::jsonb));
end;
$$;

comment on function public.admin_case_support_contacts(uuid) is
  'Staff: the child helpline and emergency contacts for the country of the account in a case, or the international directories (S1-E10-10, S1-E10-25).';
revoke execute on function public.admin_case_support_contacts(uuid) from public, anon;
grant execute on function public.admin_case_support_contacts(uuid) to authenticated;
