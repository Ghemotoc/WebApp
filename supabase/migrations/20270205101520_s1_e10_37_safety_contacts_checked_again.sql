/*
 * Migration: the safety contacts, checked again on 24 December 2026 (S1-E10-37; SAFETY).
 *
 * Why: the staff page warns when a contact was not checked for 45 days. The first 81 rows date from
 * 17 and 24 October 2026. SAFETY read them again on 24 December, each on the service's own or
 * official page.
 * What it does: corrects 9 contacts, adds 4 missing ones, then writes the new check date on 75 rows.
 * Six rows keep the old date, because only an undated copy of their page could be read: a member of
 * staff confirms those on Staff > Safety contacts.
 * Safe to run twice, and it never touches a row that staff have confirmed or changed since.
 * Rows are named by country, kind and position, which are unique together.
 * Who reads the result: Contact us, the report screens and the help card, through safety_contacts.
 * Guarded by supabase/tests/database/692-safety-contacts-checked-again.test.sql.
 */

-- Step 1: the nine corrections. A null keeps what the row has.
update public.safety_contacts as contacts
set label = coalesce(given.label, contacts.label),
    phone_number = coalesce(given.phone_number, contacts.phone_number),
    link = coalesce(given.link, contacts.link),
    opening_hours = coalesce(given.opening_hours, contacts.opening_hours),
    opening_hours_ro = coalesce(given.opening_hours_ro, contacts.opening_hours_ro),
    note = coalesce(given.note, contacts.note),
    confidence = coalesce(given.confidence, contacts.confidence)
from (values
  -- South Africa: children call 116. The number shown until now is one digit short.
  ('ZA', 'child_helpline', 1, null, '116', null, null, null,
   'Earlier number 0800 055 555 was due to be phased out in 2022', null),
  -- South Africa: official source instead of a newspaper, and plain names.
  ('ZA', 'emergency', 1, 'Police emergency (SAPS)', null, 'https://westerncape.gov.za/service/calling-help-emergency', null, null, null, 'High'),
  ('ZA', 'emergency', 2, 'Emergency number from a mobile phone', null, 'https://westerncape.gov.za/service/calling-help-emergency', null, null, null, 'High'),
  -- South Africa: the hotline also takes calls (fpb.org.za/child-protection).
  ('ZA', 'csam_hotline', 1, null, '0800 148 148', null, null, null, null, null),
  -- New Zealand: the old form address sends people on to a page that gave an error.
  ('NZ', 'csam_hotline', 2, null, null, 'https://netsafe.org.nz/report', null, null, null, null),
  -- Singapore: the Commission's own site, which leads to its report form.
  ('SG', 'csam_hotline', 1, null, null, 'https://www.osc.gov.sg', null, null, null, null),
  -- Romania: visitors no longer read a check date inside the opening hours.
  ('RO', 'child_helpline', 1, null, null, null, 'Mon to Fri 10:00 to 20:00', 'Luni până vineri, 10:00-20:00',
   'Email vorbestecunoi@telefonulcopilului.ro', null),
  -- United States: the hours are now on the service's own page.
  ('US', 'child_helpline', 1, null, null, null, '24/7', '24/7', 'Not a reporting line', null),
  -- United Kingdom: staff note only, the Welsh line has its own hours.
  ('GB', 'crisis_youth', 1, null, null, null, null, null, 'Welsh line 0808 164 0123, every day 7pm to 11pm', null)
) as given (country_code, kind, position, label, phone_number, link, opening_hours, opening_hours_ro, note, confidence)
where contacts.country_code = given.country_code
  and contacts.kind = given.kind::public.safety_contact_kind
  and contacts.position = given.position
  and contacts.checked_by = 'research G4';

-- Step 2: numbers that were missing. India had no phone number at all, South Africa no crisis line.
insert into public.safety_contacts
  (country_code, kind, position, label, phone_number, link, opening_hours, opening_hours_ro, confidence,
   last_checked_on, checked_by)
select given.country_code, given.kind::public.safety_contact_kind, given.position, given.label,
  given.phone_number, given.link, given.opening_hours, given.opening_hours_ro, given.confidence,
  date '2026-12-24', 'SAFETY, 24 Dec 2026'
from (values
  ('IN', 'emergency', 1, 'Emergency Response Support System', '112', 'https://112.gov.in/about', null, null, 'High'),
  ('IN', 'child_helpline', 1, 'Child Helpline', '1098', 'https://childhelplineinternational.org/helplines/', null, null, 'High'),
  ('IN', 'crisis_youth', 1, 'Tele MANAS', '14416', 'https://pib.gov.in/PressReleasePage.aspx?PRID=2100593', '24/7', '24/7', 'High'),
  ('ZA', 'crisis_youth', 1, 'SADAG Suicide Crisis Helpline', '0800 567 567', 'https://sadag.org/', '24/7', '24/7', 'High')
) as given (country_code, kind, position, label, phone_number, link, opening_hours, opening_hours_ro, confidence)
where not exists (
  select 1 from public.safety_contacts as existing
  where existing.country_code = given.country_code
    and existing.kind = given.kind::public.safety_contact_kind
);

-- Step 3: the new check date on the rows read again today. Last, because steps 1 and 3 find rows by the old name.
update public.safety_contacts
set last_checked_on = date '2026-12-24', checked_by = 'SAFETY, 24 Dec 2026'
where checked_by = 'research G4'
  -- The six a person still confirms: text-to-911 in the US and five Australian rows.
  and not (country_code = 'US' and kind = 'emergency' and position = 2)
  and not (country_code = 'AU' and kind in ('emergency', 'csam_hotline', 'regulator'));
