/*
 * S1-E7-04: quiet hours and reminders follow the member's own clock (Oscar, BUILD ORDER, 23 Dec 2026).
 *
 * Why: the under-18 quiet hours (Q50: 22:00 to 07:00) were counted in Romanian time for everyone, so
 * in Australia they fell in the day and left the night open.
 *
 * What it does:
 * 1. Keeps the name of the member's time zone ("Europe/Stockholm"), read from the device while they
 *    are signed in: save_my_time_zone().
 * 2. person_time_zone() answers which clock counts for a member: the saved zone, else the main zone
 *    of their country, else Romania's.
 * 3. Notification emails, message emails, the daily email and the class reminders use that clock.
 *    The reading streak keeps its own zone (IDEAS-1b), which now follows the device too, for new
 *    reading only: earlier days stay as they were counted.
 * 4. Everything waits behind the switch `member_time_zone`, off until the Privacy notice that names
 *    the time zone is live (S1-E14-11; Vera and Laura, 23 Dec 2026). While it is off, nothing is saved
 *    and every rule keeps Romanian time.
 *
 * Privacy (Vera, PRIVACY, 23 Dec 2026): only the latest zone name is kept, without a history or a date;
 * only the member can read it (policy profiles_select_own); no staff function returns it and nothing
 * logs it. It is used only for quiet hours, reminders and the member's own reading days, never for the
 * country, age rules, moderation, statistics, suggestions or ads. It is in the member's data copy and
 * goes with the account.
 * No email to a member names a time of day today; one that does later uses person_time_zone() too.
 * Test: supabase/tests/database/630-member-time-zone.test.sql.
 */

/* ---------- 1. The switch and the saved zone ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('member_time_zone', false, true,
   'While on, quiet hours, reminders and reading days follow each member''s own clock: the time zone of the device is saved while they are signed in (S1-E7-04). Switch it on only once the Privacy notice names the time zone. Off: Romanian time for everyone.')
on conflict (key) do nothing;

alter table public.profiles add column time_zone text
  constraint profiles_time_zone_is_a_name check (time_zone ~ '^[A-Za-z]+(/[A-Za-z0-9_+-]+){1,2}$');
comment on column public.profiles.time_zone is
  'The latest time zone of the member''s device, for quiet hours and reminders only; read only by the member (S1-E7-04).';

/**
 * save_my_time_zone: keeps the time zone of the signed-in member's device, over the earlier one.
 *
 * "UTC" and the other names without a place count as unknown, because some private browsers always
 * say UTC (Vera, 23 Dec 2026): the earlier zone, or the country, keeps deciding.
 * Inputs: device_time_zone, the browser's name for it ("Europe/Stockholm").
 * Returns: true when a new zone was saved; false when nothing changed (the switch is off, the name is
 *   unknown or already kept, or the account is a staff account).
 * Errors: insufficient_privilege when nobody is signed in.
 * Called by: src/features/time-zone/hooks/useSaveTimeZone.ts, once per visit.
 */
create function public.save_my_time_zone(device_time_zone text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  if caller_id is null then
    raise exception 'Log in first.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: only with the switch on, and only a name that says a place.
  if not public.is_feature_enabled('member_time_zone')
     or device_time_zone is null
     or device_time_zone !~ '^[A-Z][A-Za-z]+/'
     or device_time_zone ~ '^Etc/'
     or not public.is_known_time_zone(device_time_zone) then
    return false;
  end if;
  -- Step 2: the latest one only; the same zone again writes nothing.
  update public.profiles set time_zone = device_time_zone
  where profiles.id = caller_id and profiles.deleted_at is null and not profiles.is_staff_account
    and profiles.time_zone is distinct from device_time_zone;
  if not found then
    return false;
  end if;
  -- Step 3: a reading streak counts its next days on the same clock.
  update public.reading_habits set time_zone = device_time_zone
  where reading_habits.user_id = caller_id and reading_habits.time_zone <> device_time_zone;
  return true;
end;
$$;
comment on function public.save_my_time_zone(text) is
  'Keeps the time zone of the signed-in member''s device for quiet hours and reminders (S1-E7-04).';
revoke execute on function public.save_my_time_zone(text) from public, anon;
grant execute on function public.save_my_time_zone(text) to authenticated;


/* ---------- 2. Which clock counts ---------- */

/**
 * main_time_zone_of_country: the time zone most people in a country live in.
 *
 * From the public-domain time zone database's list of countries (zone.tab); where a country has
 * several zones, the one with the most people.
 * Inputs: the country's two letters. Returns: the zone's name, or null for a country we don't know.
 * Internal: person_time_zone().
 */
create function public.main_time_zone_of_country(country text)
returns text
language sql
immutable
set search_path = ''
as $$
  select '{
    "AD":"Europe/Andorra", "AE":"Asia/Dubai", "AF":"Asia/Kabul", "AG":"America/Antigua",
    "AI":"America/Anguilla", "AL":"Europe/Tirane", "AM":"Asia/Yerevan", "AO":"Africa/Luanda",
    "AQ":"Antarctica/McMurdo", "AR":"America/Argentina/Buenos_Aires", "AS":"Pacific/Pago_Pago",
    "AT":"Europe/Vienna", "AU":"Australia/Sydney", "AW":"America/Aruba", "AX":"Europe/Mariehamn",
    "AZ":"Asia/Baku", "BA":"Europe/Sarajevo", "BB":"America/Barbados", "BD":"Asia/Dhaka",
    "BE":"Europe/Brussels", "BF":"Africa/Ouagadougou", "BG":"Europe/Sofia", "BH":"Asia/Bahrain",
    "BI":"Africa/Bujumbura", "BJ":"Africa/Porto-Novo", "BL":"America/St_Barthelemy", "BM":"Atlantic/Bermuda",
    "BN":"Asia/Brunei", "BO":"America/La_Paz", "BQ":"America/Kralendijk", "BR":"America/Sao_Paulo",
    "BS":"America/Nassau", "BT":"Asia/Thimphu", "BW":"Africa/Gaborone", "BY":"Europe/Minsk",
    "BZ":"America/Belize", "CA":"America/Toronto", "CC":"Indian/Cocos", "CD":"Africa/Kinshasa",
    "CF":"Africa/Bangui", "CG":"Africa/Brazzaville", "CH":"Europe/Zurich", "CI":"Africa/Abidjan",
    "CK":"Pacific/Rarotonga", "CL":"America/Santiago", "CM":"Africa/Douala", "CN":"Asia/Shanghai",
    "CO":"America/Bogota", "CR":"America/Costa_Rica", "CU":"America/Havana", "CV":"Atlantic/Cape_Verde",
    "CW":"America/Curacao", "CX":"Indian/Christmas", "CY":"Asia/Nicosia", "CZ":"Europe/Prague",
    "DE":"Europe/Berlin", "DJ":"Africa/Djibouti", "DK":"Europe/Copenhagen", "DM":"America/Dominica",
    "DO":"America/Santo_Domingo", "DZ":"Africa/Algiers", "EC":"America/Guayaquil", "EE":"Europe/Tallinn",
    "EG":"Africa/Cairo", "EH":"Africa/El_Aaiun", "ER":"Africa/Asmara", "ES":"Europe/Madrid",
    "ET":"Africa/Addis_Ababa", "FI":"Europe/Helsinki", "FJ":"Pacific/Fiji", "FK":"Atlantic/Stanley",
    "FM":"Pacific/Pohnpei", "FO":"Atlantic/Faroe", "FR":"Europe/Paris", "GA":"Africa/Libreville",
    "GB":"Europe/London", "GD":"America/Grenada", "GE":"Asia/Tbilisi", "GF":"America/Cayenne",
    "GG":"Europe/Guernsey", "GH":"Africa/Accra", "GI":"Europe/Gibraltar", "GL":"America/Nuuk",
    "GM":"Africa/Banjul", "GN":"Africa/Conakry", "GP":"America/Guadeloupe", "GQ":"Africa/Malabo",
    "GR":"Europe/Athens", "GS":"Atlantic/South_Georgia", "GT":"America/Guatemala", "GU":"Pacific/Guam",
    "GW":"Africa/Bissau", "GY":"America/Guyana", "HK":"Asia/Hong_Kong", "HN":"America/Tegucigalpa",
    "HR":"Europe/Zagreb", "HT":"America/Port-au-Prince", "HU":"Europe/Budapest", "ID":"Asia/Jakarta",
    "IE":"Europe/Dublin", "IL":"Asia/Jerusalem", "IM":"Europe/Isle_of_Man", "IN":"Asia/Kolkata",
    "IO":"Indian/Chagos", "IQ":"Asia/Baghdad", "IR":"Asia/Tehran", "IS":"Atlantic/Reykjavik",
    "IT":"Europe/Rome", "JE":"Europe/Jersey", "JM":"America/Jamaica", "JO":"Asia/Amman", "JP":"Asia/Tokyo",
    "KE":"Africa/Nairobi", "KG":"Asia/Bishkek", "KH":"Asia/Phnom_Penh", "KI":"Pacific/Tarawa",
    "KM":"Indian/Comoro", "KN":"America/St_Kitts", "KP":"Asia/Pyongyang", "KR":"Asia/Seoul", "KW":"Asia/Kuwait",
    "KY":"America/Cayman", "KZ":"Asia/Almaty", "LA":"Asia/Vientiane", "LB":"Asia/Beirut",
    "LC":"America/St_Lucia", "LI":"Europe/Vaduz", "LK":"Asia/Colombo", "LR":"Africa/Monrovia",
    "LS":"Africa/Maseru", "LT":"Europe/Vilnius", "LU":"Europe/Luxembourg", "LV":"Europe/Riga",
    "LY":"Africa/Tripoli", "MA":"Africa/Casablanca", "MC":"Europe/Monaco", "MD":"Europe/Chisinau",
    "ME":"Europe/Podgorica", "MF":"America/Marigot", "MG":"Indian/Antananarivo", "MH":"Pacific/Majuro",
    "MK":"Europe/Skopje", "ML":"Africa/Bamako", "MM":"Asia/Yangon", "MN":"Asia/Ulaanbaatar", "MO":"Asia/Macau",
    "MP":"Pacific/Saipan", "MQ":"America/Martinique", "MR":"Africa/Nouakchott", "MS":"America/Montserrat",
    "MT":"Europe/Malta", "MU":"Indian/Mauritius", "MV":"Indian/Maldives", "MW":"Africa/Blantyre",
    "MX":"America/Mexico_City", "MY":"Asia/Kuala_Lumpur", "MZ":"Africa/Maputo", "NA":"Africa/Windhoek",
    "NC":"Pacific/Noumea", "NE":"Africa/Niamey", "NF":"Pacific/Norfolk", "NG":"Africa/Lagos",
    "NI":"America/Managua", "NL":"Europe/Amsterdam", "NO":"Europe/Oslo", "NP":"Asia/Kathmandu",
    "NR":"Pacific/Nauru", "NU":"Pacific/Niue", "NZ":"Pacific/Auckland", "OM":"Asia/Muscat",
    "PA":"America/Panama", "PE":"America/Lima", "PF":"Pacific/Tahiti", "PG":"Pacific/Port_Moresby",
    "PH":"Asia/Manila", "PK":"Asia/Karachi", "PL":"Europe/Warsaw", "PM":"America/Miquelon",
    "PN":"Pacific/Pitcairn", "PR":"America/Puerto_Rico", "PS":"Asia/Gaza", "PT":"Europe/Lisbon",
    "PW":"Pacific/Palau", "PY":"America/Asuncion", "QA":"Asia/Qatar", "RE":"Indian/Reunion",
    "RO":"Europe/Bucharest", "RS":"Europe/Belgrade", "RU":"Europe/Moscow", "RW":"Africa/Kigali",
    "SA":"Asia/Riyadh", "SB":"Pacific/Guadalcanal", "SC":"Indian/Mahe", "SD":"Africa/Khartoum",
    "SE":"Europe/Stockholm", "SG":"Asia/Singapore", "SH":"Atlantic/St_Helena", "SI":"Europe/Ljubljana",
    "SJ":"Arctic/Longyearbyen", "SK":"Europe/Bratislava", "SL":"Africa/Freetown", "SM":"Europe/San_Marino",
    "SN":"Africa/Dakar", "SO":"Africa/Mogadishu", "SR":"America/Paramaribo", "SS":"Africa/Juba",
    "ST":"Africa/Sao_Tome", "SV":"America/El_Salvador", "SX":"America/Lower_Princes", "SY":"Asia/Damascus",
    "SZ":"Africa/Mbabane", "TC":"America/Grand_Turk", "TD":"Africa/Ndjamena", "TF":"Indian/Kerguelen",
    "TG":"Africa/Lome", "TH":"Asia/Bangkok", "TJ":"Asia/Dushanbe", "TK":"Pacific/Fakaofo", "TL":"Asia/Dili",
    "TM":"Asia/Ashgabat", "TN":"Africa/Tunis", "TO":"Pacific/Tongatapu", "TR":"Europe/Istanbul",
    "TT":"America/Port_of_Spain", "TV":"Pacific/Funafuti", "TW":"Asia/Taipei", "TZ":"Africa/Dar_es_Salaam",
    "UA":"Europe/Kiev", "UG":"Africa/Kampala", "UM":"Pacific/Wake", "US":"America/New_York",
    "UY":"America/Montevideo", "UZ":"Asia/Tashkent", "VA":"Europe/Vatican", "VC":"America/St_Vincent",
    "VE":"America/Caracas", "VG":"America/Tortola", "VI":"America/St_Thomas", "VN":"Asia/Ho_Chi_Minh",
    "VU":"Pacific/Efate", "WF":"Pacific/Wallis", "WS":"Pacific/Apia", "XK":"Europe/Belgrade", "YE":"Asia/Aden",
    "YT":"Indian/Mayotte", "ZA":"Africa/Johannesburg", "ZM":"Africa/Lusaka", "ZW":"Africa/Harare"
  }'::jsonb ->> country;
$$;
comment on function public.main_time_zone_of_country(text) is
  'Internal: the time zone most people in a country live in (S1-E7-04).';
revoke execute on function public.main_time_zone_of_country(text) from public, anon, authenticated;

/**
 * person_time_zone: the clock that counts for a member's quiet hours and reminders.
 *
 * Inputs: person_id. Returns: the saved zone, else the main zone of their country, else
 * Europe/Bucharest; always Europe/Bucharest while the switch is off.
 * Internal: never shown to anyone else, not even as a time in a message to another person.
 */
create function public.person_time_zone(person_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select coalesce(profiles.time_zone, public.main_time_zone_of_country(profiles.country_code))
     from public.profiles
     where profiles.id = person_id and public.is_feature_enabled('member_time_zone')),
    'Europe/Bucharest');
$$;
comment on function public.person_time_zone(uuid) is
  'Internal: the time zone that counts for a member''s quiet hours and reminders (S1-E7-04).';
revoke execute on function public.person_time_zone(uuid) from public, anon, authenticated;


/* ---------- 3. Emails and reminders on that clock ---------- */

/**
 * instant_email_send_time: when an instant email may go. As in the design books S5 version; the
 * quiet hours are now read on the person's own clock.
 */
create or replace function public.instant_email_send_time(person_id uuid, made_at timestamp with time zone)
returns timestamp with time zone
language plpgsql stable security definer
set search_path = ''
as $$
declare
  person public.profiles;
  choices jsonb;
  quiet_end timestamp;
  person_zone text := public.person_time_zone(person_id);
begin
  -- Step 1: adults get their instant emails at once.
  if not public.is_under_18_or_unknown(person_id) then
    return made_at;
  end if;
  -- Step 2: the same quiet hours as message emails (always on under 18, Q50), on the person's own clock.
  select * into person from public.profiles where profiles.id = person_id;
  if person.id is null then
    return made_at;
  end if;
  choices := public.message_email_choices(person);
  quiet_end := public.quiet_hours_end_after(made_at at time zone person_zone,
    (choices ->> 'quiet_from')::time, (choices ->> 'quiet_until')::time);
  -- Step 3: inside quiet hours, the email waits for their end.
  if quiet_end is null then
    return made_at;
  end if;
  return quiet_end at time zone person_zone;
end;
$$;
comment on function public.instant_email_send_time(uuid, timestamptz) is
  'Internal: when an instant email may go; under 18, after quiet hours on their own clock (design books S5; Q50; S1-E7-04).';

/**
 * message_email_send_time: when a message email may leave. As in IDEAS-2 idea 6; the quiet hours are
 * now read on the person's own clock.
 */
create or replace function public.message_email_send_time(person_id uuid, queued_at timestamp with time zone)
returns timestamp with time zone
language plpgsql stable security definer
set search_path = ''
as $$
declare
  choices jsonb;
  earliest timestamptz := queued_at + interval '5 minutes';
  quiet_end timestamp;
  person_zone text := public.person_time_zone(person_id);
begin
  -- Step 1: the person's choices; without quiet hours the email goes after the short wait.
  select public.message_email_choices(profiles) into choices
  from public.profiles where profiles.id = person_id;
  if choices is null or not (choices ->> 'quiet_hours_on')::boolean then
    return earliest;
  end if;
  -- Step 2: inside quiet hours, the email waits for their end, on the person's own clock.
  quiet_end := public.quiet_hours_end_after(earliest at time zone person_zone,
    (choices ->> 'quiet_from')::time, (choices ->> 'quiet_until')::time);
  if quiet_end is null then
    return earliest;
  end if;
  return quiet_end at time zone person_zone;
end;
$$;
comment on function public.message_email_send_time(uuid, timestamptz) is
  'Internal: when a message email may leave: 5 minutes on, after quiet hours on their own clock (IDEAS-2 idea 6; S1-E7-04).';
comment on column public.profiles.message_quiet_from is
  'When message quiet hours start, on the member''s clock (person_time_zone()); empty means the default for the age group.';
comment on column public.profiles.message_quiet_until is
  'When message quiet hours end, on the member''s clock (person_time_zone()); empty means 07:00.';

/**
 * queue_daily_digests: as in S1-E7-02, one email a day at 06:00 UTC. That is the evening or the night
 * in the Americas, so under 18 it now waits for the end of quiet hours.
 */
create or replace function public.queue_daily_digests()
returns integer
language plpgsql security definer
set search_path = ''
as $$
declare
  queued integer;
begin
  insert into public.email_outbox (user_id, delivery, notification_ids, send_after)
  select notifications.user_id, 'daily', array_agg(notifications.id order by notifications.updated_at desc),
    -- Under 18, a digest that falls in quiet hours waits for their end (Q50).
    case when public.is_feature_enabled('member_time_zone')
      then public.instant_email_send_time(notifications.user_id, now()) end
  from public.notifications
  where notifications.read_at is null
    and notifications.updated_at > now() - interval '1 day'
    and public.email_delivery_for(notifications.user_id, notifications.kind) = 'daily'
    and not exists (select 1 from public.email_outbox
                    where notifications.id = any (email_outbox.notification_ids))
  group by notifications.user_id;
  get diagnostics queued = row_count;
  return queued;
end;
$$;

/**
 * send_assignment_reminders: as in CALM-7d, one reminder in the 24 hours before an assignment is due.
 * Quiet hours are now each student's own, so one class with students in two countries is reminded
 * at two moments.
 */
create or replace function public.send_assignment_reminders(run_at timestamp with time zone default now())
returns integer
language plpgsql security definer
set search_path = ''
as $$
declare
  due_student record;
  sent integer := 0;
begin
  -- Step 0: forget reminders 30 days after their due moment (storage limitation, GDPR art. 5(1)(e)).
  delete from public.assignment_reminders where assignment_reminders.due_at < run_at - interval '30 days';
  -- Step 1: each student who hasn't replied to an assignment due in the next 24 hours and wasn't
  -- reminded, never in the student's own quiet hours (22:00 to 07:00). The first run outside them
  -- inside that window sends it.
  for due_student in
    select forum_threads.id as thread_id, forum_threads.due_at, spaces.id as space_id,
           space_members.user_id
    from public.forum_threads
    join public.forums on forums.id = forum_threads.forum_id
    join public.spaces on spaces.id = forums.space_id and spaces.kind = 'class'
    join public.space_members on space_members.space_id = spaces.id
    join public.profiles on profiles.id = space_members.user_id
    where forum_threads.due_at > run_at
      and forum_threads.due_at <= run_at + interval '24 hours'
      and forum_threads.deleted_at is null
      and forum_threads.locked_at is null
      and spaces.deleted_at is null
      and not public.space_is_locked(spaces)
      and space_members.status = 'active'
      and space_members.role = 'member'
      and profiles.deleted_at is null
      and not exists (select 1 from public.forum_posts
                      where forum_posts.thread_id = forum_threads.id
                        and forum_posts.user_id = space_members.user_id
                        and forum_posts.deleted_at is null)
      and not exists (select 1 from public.assignment_reminders as reminders
                      where reminders.thread_id = forum_threads.id
                        and reminders.user_id = space_members.user_id
                        and reminders.due_at = forum_threads.due_at)
      and not public.is_in_quiet_hours((run_at at time zone public.person_time_zone(space_members.user_id))::time)
  loop
    -- Step 2: remember it first, so a second run sends nothing; when another run got there
    -- first, the row already exists and nothing is sent.
    insert into public.assignment_reminders (user_id, thread_id, due_at)
    values (due_student.user_id, due_student.thread_id, due_student.due_at)
    on conflict do nothing;
    if not found then
      continue;
    end if;
    perform public.notify(due_student.user_id, 'assignment_due', null,
      jsonb_build_object('forum_thread_id', due_student.thread_id, 'space_id', due_student.space_id));
    sent := sent + 1;
  end loop;
  return sent;
end;
$$;


/* ---------- 4. The zone goes with the account ---------- */

/**
 * erase_closed_account: as before (S1-E13-03), and it empties the time zone.
 */
create or replace function public.erase_closed_account(target_user_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  -- Step 1: the profile: deleted, with its personal details gone (the date of birth included).
  update public.profiles
  set deleted_at = coalesce(profiles.deleted_at, now()), birth_date = null, birth_year = null, birth_month = null,
      age_checked_at = null, age_check_method = null, pen_name = null, pen_name_changed_at = null,
      bio = '', headline = '', website_url = null, birthday_month = null, region_code = null, country_code = null,
      time_zone = null,
      legal_region_code = '',
      shows_online_status = false, last_active_at = null, marketing_email_opt_in = false,
      teacher_badge_since = null, messages_from = null, profile_visible_to = null
  where profiles.id = target_user_id;
  -- Step 2: the login: no email, no password, no passkeys, no way back in.
  delete from auth.refresh_tokens where refresh_tokens.user_id = target_user_id::text;
  delete from auth.sessions where sessions.user_id = target_user_id;
  delete from auth.identities where identities.user_id = target_user_id;
  delete from auth.webauthn_credentials where webauthn_credentials.user_id = target_user_id;
  update auth.users
  set email = target_user_id::text || '@deleted.invalid', encrypted_password = '',
      raw_user_meta_data = '{}'::jsonb, phone = null, banned_until = now() + interval '100 years'
  where users.id = target_user_id;
end;
$$;
