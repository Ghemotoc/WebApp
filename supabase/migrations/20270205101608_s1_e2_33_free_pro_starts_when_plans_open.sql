/*
 * Migration: free Pro starts on the day plans open (story S1-E2-33; Robert, 28 Dec 2026, 07:38 UTC:
 * "From the day plans open."; 07:41 UTC, on the 24 invitation months: "Yes, start both when plans
 * open").
 *
 * Why: every member uses Premium free until payments start, so months counted from the day a person
 * joins would run out while everything is free anyway. The rule is in section 12 of the Terms (1.2).
 * What it does:
 *   1. The setting plans_open_at: the day plans open, empty until a release fills it.
 *   2. plans_open_since() and free_pro_end(): when free Pro ends, worked out from that day.
 *   3. has_pro() and my_premium() follow them: no end date until plans open.
 *   4. The public words in ten languages: the offer lines, "Is it free?", the Help page about plans,
 *      the plans page and the ready support answer.
 * What stays: profiles.pro_until and grant_sign_up_pro(). The date kept at sign-up is the earliest
 *   end that member was promised, and free_pro_end() never goes below it.
 * Who calls the functions: can_use_premium() and Settings > Plan (PlanSettingsSection).
 * Errors: raises check_violation when a page would no longer pass the checks that Publish runs.
 * Tested in: supabase/tests/database/708-free-pro-starts-when-plans-open.test.sql.
 */

/* ---------- 1. The day plans open ---------- */

-- Empty (a JSON null) means "not yet". Staff can't fill it from the settings page, because
-- setting_value_problem() refuses to change the kind of a value: plans open only through a release,
-- together with the payment terms.
insert into public.settings (key, value, is_public, description) values
  ('plans_open_at', 'null'::jsonb, false,
   'The first moment anyone can buy a paid plan; empty until then. Free Pro counts from it (S1-E2-33; Robert, 28 Dec 2026). Set only by a release.')
on conflict (key) do nothing;

/* ---------- 2. When free Pro starts and ends ---------- */

/**
 * The moment plans opened.
 * Returns: that moment, or null while plans are not open (no date yet, or a date still ahead).
 * Where it fits: free_pro_end() counts the free months from it.
 */
create or replace function public.plans_open_since()
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select opening.opens_at
  from (select (public.setting_value('plans_open_at') #>> '{}')::timestamptz as opens_at) as opening
  where opening.opens_at <= now();
$$;
comment on function public.plans_open_since() is
  'Internal: the moment plans opened, or null while they are not open (S1-E2-33; Robert, 28 Dec 2026).';
revoke all on function public.plans_open_since() from public, anon, authenticated;

/**
 * When a member's free Pro ends.
 * Inputs: the end kept at sign-up (the day of joining plus the free months) and the reason.
 * Returns: null while plans are not open, because no end is known yet. Afterwards the later of the
 *   end kept at sign-up and the opening day plus the free months. So a member who joined before the
 *   opening counts from the opening, one who joins later counts from the day of joining, and no
 *   end ever moves earlier (Laura, 28 Dec 2026).
 * Where it fits: has_pro() and my_premium() ask it.
 */
create or replace function public.free_pro_end(end_from_joining timestamptz, reason text)
returns timestamptz
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  opened_at timestamptz := public.plans_open_since();
  free_months integer;
begin
  -- Step 1: no free Pro, or plans are not open: there is no end to show.
  if opened_at is null or reason is null then
    return null;
  end if;
  -- Step 2: 24 months after an invitation, else 12 (the two settings grant_sign_up_pro() reads).
  if reason = 'invite_link' then
    free_months := coalesce(public.setting_value('pro_months_invite_link') #>> '{}', '24')::integer;
  else
    free_months := coalesce(public.setting_value('pro_months_early_member') #>> '{}', '12')::integer;
  end if;
  -- Step 3: the later of the two ends.
  return greatest(end_from_joining, opened_at + make_interval(months => free_months));
end;
$$;
comment on function public.free_pro_end(timestamptz, text) is
  'Internal: when free Pro ends: null until plans open, then the later of the end kept at sign-up and the opening day plus the free months (S1-E2-33; Robert, 28 Dec 2026).';
revoke all on function public.free_pro_end(timestamptz, text) from public, anon, authenticated;

/* ---------- 3. The two readers ---------- */

/**
 * Whether the signed-in member has free Pro now.
 * Returns: true for a member who earned it, until free_pro_end(); while plans are not open it has no
 *   end. False for everyone else and for a signed-out caller.
 * Where it fits: can_use_premium() asks it once premium is no longer open to all.
 */
create or replace function public.has_pro()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where profiles.id = (select auth.uid())
      and profiles.pro_reason is not null
      and coalesce(public.free_pro_end(profiles.pro_until, profiles.pro_reason) > now(), true)
  );
$$;
comment on function public.has_pro() is
  'Internal: true while the signed-in member''s free Pro lasts; it has no end until plans open (OPEN-SIGNUP, S1-E2-33; Robert, 2 and 28 Dec 2026).';

/**
 * What the signed-in account may use of premium.
 * Returns: openToAll, each feature's answer, the free limits, proReason (null without free Pro) and
 *   proUntil (null until plans open, because the end is not known yet).
 * Errors: insufficient_privilege when signed out.
 * Where it fits: usePremium() and Settings > Plan read it.
 */
create or replace function public.my_premium()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  pro record;
begin
  -- Step 1: signed in.
  if auth.uid() is null then
    raise exception 'Sign in to see premium.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the member's free Pro, while it lasts, and its end once plans are open.
  select profiles.pro_reason as reason,
    public.free_pro_end(profiles.pro_until, profiles.pro_reason) as ends_at
  into pro
  from public.profiles where profiles.id = (select auth.uid()) and public.has_pro();
  -- Step 3: the answer.
  return jsonb_build_object(
    'openToAll', coalesce((public.setting_value('premium_open_to_all'))::boolean, false),
    'features', jsonb_build_object(
      'atlas_series', public.can_use_premium('atlas_series'),
      'atlas_pdf', public.can_use_premium('atlas_pdf'),
      'story_stats_deep', public.can_use_premium('story_stats_deep'),
      'atlas_unlimited', public.can_use_premium('atlas_unlimited')),
    'freeLimits', public.setting_value('premium_free_limits'),
    'proUntil', pro.ends_at,
    'proReason', pro.reason);
end;
$$;

comment on column public.profiles.pro_until is
  'The earliest end of this member''s free Pro: the day of joining plus the free months; null for no Pro. The real end counts from the day plans open: free_pro_end() (OPEN-SIGNUP, S1-E2-33; Robert, 2 and 28 Dec 2026).';
comment on function public.grant_sign_up_pro(uuid) is
  'Internal: free Pro at sign-up: 24 months after an invite link, else 12 for a sign-up before pro_early_member_until. The months start when plans open: free_pro_end() (OPEN-SIGNUP, S1-E2-33; Robert, 2 and 28 Dec 2026).';

/* ---------- 4. The words ---------- */

-- Each row puts a new text in the place of an old one. A line that staff changed by hand no longer
-- has the old text, so it stays theirs, and running the file twice changes nothing.
create temporary table free_pro_words
  (entry text, language_code text, place text[], old_text text, new_text text);
insert into free_pro_words (entry, language_code, place, old_text, new_text) values
  ('is-it-free', 'en', '{answer}', 'Yes. Reading, writing and comments stay free. Join by 31 January 2027 and Pro is free for 12 months, or 24 with an invite link.', 'Yes. Reading, writing and comments stay free. Join by 31 January 2027 and Pro is free for 12 months once plans open. With an invite link it’s 24 months.'),
  ('plans-and-free-pro', 'en', '{body}', 'It names the plan, says why the account has it and shows the date it ends.', 'It names the plan and says why the account has it.'),
  ('plans-and-free-pro', 'en', '{body}', E'- People who join through an invitation get Pro free for 24 months.\n- Everyone who joins by 31 January 2027 gets it free for 12 months.\n\nPro is added when the account is made, so there is no code to type.', E'- People who join through an invitation get Pro free for 24 months once plans open.\n- Everyone who joins by 31 January 2027 gets it free for 12 months once plans open.\n\nPro is added when the account is made, so there is no code to type.\n\nFree Pro starts when plans open. Until then, every member gets every Premium feature free.'),
  ('plans', 'en', '{blocks,0,en,intro}', 'Join by 31 January 2027: Pro free for 12 months.', 'Join by 31 January 2027: Pro free for 12 months once plans open.'),
  ('plans', 'en', '{blocks,4,en,items,1,answer}', 'Each member stays on Free or picks a plan. Members who join by 31 January 2027 get Pro free for 12 months, or 24 with an invite link.', 'Each member stays on Free or picks a plan. Members who join by 31 January 2027 get Pro free for 12 months once plans open. With an invite link it’s 24 months.'),
  ('is-it-free', 'ro', '{answer}', 'Da. Cititul, scrisul și comentariile rămân gratuite. Te înscrii până pe 31 ianuarie 2027 și ai Pro gratuit 12 luni, sau 24 cu un link de invitație.', 'Da. Cititul, scrisul și comentariile rămân gratuite. Te înscrii până pe 31 ianuarie 2027 și ai Pro gratuit 12 luni de la deschiderea planurilor. Cu un link de invitație sunt 24 de luni.'),
  ('plans-and-free-pro', 'ro', '{body}', 'Acolo scrie ce plan are contul, de ce îl are și până când.', 'Acolo scrie ce plan are contul și de ce îl are.'),
  ('plans-and-free-pro', 'ro', '{body}', E'- Cine intră printr-o invitație primește Pro gratuit 24 de luni.\n- Oricine se alătură până la 31 ianuarie 2027 îl primește gratuit 12 luni.\n\nPro se adaugă la crearea contului, deci nu ai de scris niciun cod.', E'- Cine intră printr-o invitație primește Pro gratuit 24 de luni de la deschiderea planurilor.\n- Oricine se alătură până la 31 ianuarie 2027 îl primește gratuit 12 luni de la deschiderea planurilor.\n\nPro se adaugă la crearea contului, deci nu ai de scris niciun cod.\n\nPro gratuit începe când se deschid planurile. Până atunci, fiecare membru primește gratuit toate funcțiile Premium.'),
  ('plans', 'ro', '{blocks,0,ro,intro}', 'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni.', 'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni de la deschiderea planurilor.'),
  ('plans', 'ro', '{blocks,4,ro,items,1,answer}', 'Fiecare membru rămâne pe Gratuit sau alege un plan. Cine se înscrie până pe 31 ianuarie 2027 are Pro gratuit 12 luni, sau 24 cu un link de invitație.', 'Fiecare membru rămâne pe Gratuit sau alege un plan. Cine se înscrie până pe 31 ianuarie 2027 are Pro gratuit 12 luni de la deschiderea planurilor. Cu un link de invitație sunt 24 de luni.'),
  ('is-it-free', 'sv', '{answer}', 'Ja. Att läsa, skriva och kommentera är och förblir gratis. Gå med senast den 31 januari 2027, så är Pro gratis i 12 månader, eller i 24 med en inbjudningslänk.', 'Ja. Att läsa, skriva och kommentera är och förblir gratis. Gå med senast den 31 januari 2027, så är Pro gratis i 12 månader när abonnemangen öppnar. Med en inbjudningslänk blir det 24 månader.'),
  ('plans-and-free-pro', 'sv', '{body}', 'Där står vilket abonnemang kontot har, varför och vilket datum det tar slut.', 'Där står vilket abonnemang kontot har och varför.'),
  ('plans-and-free-pro', 'sv', '{body}', E'- Den som går med genom en inbjudan får Pro gratis i 24 månader.\n- Alla som går med senast den 31 januari 2027 får det gratis i 12 månader.\n\nPro läggs till när kontot skapas, så det finns ingen kod att skriva.', E'- Den som går med genom en inbjudan får Pro gratis i 24 månader när abonnemangen öppnar.\n- Alla som går med senast den 31 januari 2027 får det gratis i 12 månader när abonnemangen öppnar.\n\nPro läggs till när kontot skapas, så det finns ingen kod att skriva.\n\nGratis Pro börjar när abonnemangen öppnar. Fram till dess får alla medlemmar alla Premium-funktioner gratis.'),
  ('plans-and-free-pro', 'sv', '{body}', 'Det finns tre abonnemang: Free, Pro och Premium.', 'Det finns tre abonnemang: Gratis, Pro och Premium.'),
  ('plans-and-free-pro', 'sv', '{body}', 'Berättelser och planer som du har skrivit finns kvar och går att redigera, även när de går över en gräns i Free.', 'Berättelser och planer som du har skrivit finns kvar och går att redigera, även när de går över en gräns i Gratis.'),
  ('plans', 'sv', '{blocks,0,sv,intro}', 'Gå med senast den 31 januari 2027 och få Pro gratis i 12 månader.', 'Gå med senast den 31 januari 2027 och få Pro gratis i 12 månader när abonnemangen öppnar.'),
  ('plans', 'sv', '{blocks,4,sv,items,1,answer}', 'Varje medlem stannar på Gratis eller väljer ett abonnemang. Den som går med senast den 31 januari 2027 får Pro gratis i 12 månader. Med en inbjudningslänk blir det 24 månader.', 'Varje medlem stannar på Gratis eller väljer ett abonnemang. Den som går med senast den 31 januari 2027 får Pro gratis i 12 månader när abonnemangen öppnar. Med en inbjudningslänk blir det 24 månader.'),
  ('is-it-free', 'nb', '{answer}', 'Ja. Å lese, skrive og kommentere er gratis og fortsetter å være det. Bli med senest 31. januar 2027, så er Pro gratis i 12 måneder, eller i 24 med en invitasjonslenke.', 'Ja. Å lese, skrive og kommentere er gratis og fortsetter å være det. Bli med senest 31. januar 2027, så er Pro gratis i 12 måneder når abonnementene åpner. Med en invitasjonslenke blir det 24 måneder.'),
  ('plans-and-free-pro', 'nb', '{body}', 'Der står det hvilket abonnement kontoen har, hvorfor, og hvilken dato det tar slutt.', 'Der står det hvilket abonnement kontoen har, og hvorfor.'),
  ('plans-and-free-pro', 'nb', '{body}', E'- De som blir med via en invitasjon, får Pro gratis i 24 måneder.\n- Alle som blir med senest 31. januar 2027, får det gratis i 12 måneder.\n\nPro legges til når kontoen lages, så det er ingen kode å skrive.', E'- De som blir med via en invitasjon, får Pro gratis i 24 måneder når abonnementene åpner.\n- Alle som blir med senest 31. januar 2027, får det gratis i 12 måneder når abonnementene åpner.\n\nPro legges til når kontoen lages, så det er ingen kode å skrive.\n\nGratis Pro starter når abonnementene åpner. Fram til da får alle medlemmer alle Premium-funksjoner gratis.'),
  ('plans', 'nb', '{blocks,0,nb,intro}', 'Bli med senest 31. januar 2027 og få Pro gratis i 12 måneder.', 'Bli med senest 31. januar 2027 og få Pro gratis i 12 måneder når abonnementene åpner.'),
  ('plans', 'nb', '{blocks,4,nb,items,1,answer}', 'Hvert medlem blir på Gratis eller velger et abonnement. Den som blir med senest 31. januar 2027, får Pro gratis i 12 måneder. Med en invitasjonslenke blir det 24 måneder.', 'Hvert medlem blir på Gratis eller velger et abonnement. Den som blir med senest 31. januar 2027, får Pro gratis i 12 måneder når abonnementene åpner. Med en invitasjonslenke blir det 24 måneder.'),
  ('is-it-free', 'da', '{answer}', 'Ja. Det er og bliver gratis at læse, skrive og kommentere. Bliv medlem senest 31. januar 2027, så er Pro gratis i 12 måneder, eller i 24 med et invitationslink.', 'Ja. Det er og bliver gratis at læse, skrive og kommentere. Bliv medlem senest 31. januar 2027, så er Pro gratis i 12 måneder, når abonnementerne åbner. Med et invitationslink er det 24 måneder.'),
  ('plans-and-free-pro', 'da', '{body}', 'Der står, hvilket abonnement det er, hvorfor kontoen har det, og hvilken dato det slutter.', 'Der står, hvilket abonnement det er, og hvorfor kontoen har det.'),
  ('plans-and-free-pro', 'da', '{body}', E'- De, der bliver medlem gennem en invitation, får Pro gratis i 24 måneder.\n- Alle, der bliver medlem senest 31. januar 2027, får det gratis i 12 måneder.\n\nPro bliver tilføjet, når kontoen bliver oprettet, så der er ingen kode at skrive.', E'- De, der bliver medlem gennem en invitation, får Pro gratis i 24 måneder, når abonnementerne åbner.\n- Alle, der bliver medlem senest 31. januar 2027, får det gratis i 12 måneder, når abonnementerne åbner.\n\nPro bliver tilføjet, når kontoen bliver oprettet, så der er ingen kode at skrive.\n\nGratis Pro begynder, når abonnementerne åbner. Indtil da får alle medlemmer alle Premium-funktioner gratis.'),
  ('plans', 'da', '{blocks,0,da,intro}', 'Bliv medlem senest 31. januar 2027: Pro gratis i 12 måneder.', 'Bliv medlem senest 31. januar 2027: Pro gratis i 12 måneder, når abonnementerne åbner.'),
  ('plans', 'da', '{blocks,4,da,items,1,answer}', 'Hvert medlem bliver på Gratis eller vælger et abonnement. Medlemmer, der er kommet til senest 31. januar 2027, får Pro gratis i 12 måneder, eller i 24 med et invitationslink.', 'Hvert medlem bliver på Gratis eller vælger et abonnement. Medlemmer, der er kommet til senest 31. januar 2027, får Pro gratis i 12 måneder, når abonnementerne åbner. Med et invitationslink er det 24 måneder.'),
  ('is-it-free', 'de', '{answer}', 'Ja. Lesen, Schreiben und Kommentieren bleiben kostenlos. Wenn du dich bis zum 31. Januar 2027 registrierst, ist Pro 12 Monate kostenlos, mit einem Einladungslink sogar 24.', 'Ja. Lesen, Schreiben und Kommentieren bleiben kostenlos. Wenn du dich bis zum 31. Januar 2027 registrierst, ist Pro 12 Monate kostenlos, sobald die Tarife starten. Mit einem Einladungslink sind es sogar 24.'),
  ('plans-and-free-pro', 'de', '{body}', 'Dort steht, welchen Tarif das Konto hat, warum und bis wann.', 'Dort steht, welchen Tarif das Konto hat und warum.'),
  ('plans-and-free-pro', 'de', '{body}', E'- Wer sich über eine Einladung registriert, bekommt Pro 24 Monate kostenlos.\n- Alle, die sich bis zum 31. Januar 2027 registrieren, bekommen es 12 Monate kostenlos.\n\nPro ist ab dem Anlegen des Kontos dabei, du musst also keinen Code eingeben.', E'- Wer sich über eine Einladung registriert, bekommt Pro 24 Monate kostenlos, sobald die Tarife starten.\n- Alle, die sich bis zum 31. Januar 2027 registrieren, bekommen es 12 Monate kostenlos, sobald die Tarife starten.\n\nPro ist ab dem Anlegen des Kontos dabei, du musst also keinen Code eingeben.\n\nKostenloses Pro beginnt, sobald die Tarife starten. Bis dahin bekommt jedes Mitglied jede Premium-Funktion kostenlos.'),
  ('plans', 'de', '{blocks,0,de,intro}', 'Werde bis zum 31. Januar 2027 Mitglied: Pro für 12 Monate kostenlos.', 'Werde bis zum 31. Januar 2027 Mitglied: Pro für 12 Monate kostenlos, sobald die Tarife starten.'),
  ('plans', 'de', '{blocks,4,de,items,1,answer}', 'Jedes Mitglied bleibt bei Kostenlos oder wählt einen Tarif. Wer bis zum 31. Januar 2027 Mitglied wird, bekommt Pro 12 Monate kostenlos, mit einem Einladungslink 24 Monate.', 'Jedes Mitglied bleibt bei Kostenlos oder wählt einen Tarif. Wer bis zum 31. Januar 2027 Mitglied wird, bekommt Pro 12 Monate kostenlos, sobald die Tarife starten. Mit einem Einladungslink sind es 24 Monate.'),
  ('is-it-free', 'fr', '{answer}', 'Oui. Lire, écrire et commenter restent gratuits. Si tu t’inscris au plus tard le 31 janvier 2027, Pro est gratuit pendant 12 mois, ou 24 avec un lien d’invitation.', 'Oui. Lire, écrire et commenter restent gratuits. Si tu t’inscris au plus tard le 31 janvier 2027, Pro est gratuit pendant 12 mois dès l’ouverture des formules. Avec un lien d’invitation, c’est 24 mois.'),
  ('plans-and-free-pro', 'fr', '{body}', 'Tu y vois le nom de la formule, pourquoi le compte l’a et la date où elle se termine.', 'Tu y vois le nom de la formule et pourquoi le compte l’a.'),
  ('plans-and-free-pro', 'fr', '{body}', E'- Les personnes qui s’inscrivent avec une invitation reçoivent Pro gratuitement pendant 24 mois.\n- Toutes les personnes qui s’inscrivent au plus tard le 31 janvier 2027 le reçoivent gratuitement pendant 12 mois.\n\nPro s’ajoute à la création du compte : il n’y a donc aucun code à saisir.', E'- Les personnes qui s’inscrivent avec une invitation reçoivent Pro gratuitement pendant 24 mois dès l’ouverture des formules.\n- Toutes les personnes qui s’inscrivent au plus tard le 31 janvier 2027 le reçoivent gratuitement pendant 12 mois dès l’ouverture des formules.\n\nPro s’ajoute à la création du compte : il n’y a donc aucun code à saisir.\n\nPro gratuit commence à l’ouverture des formules. D’ici là, chaque membre a toutes les fonctions Premium gratuitement.'),
  ('plans', 'fr', '{blocks,0,fr,intro}', 'Inscription au plus tard le 31 janvier 2027 : Pro gratuit pendant 12 mois.', 'Inscription au plus tard le 31 janvier 2027 : Pro gratuit pendant 12 mois dès l’ouverture des formules.'),
  ('plans', 'fr', '{blocks,4,fr,items,1,answer}', 'Chaque membre reste sur Gratuit ou choisit une formule. Une inscription au plus tard le 31 janvier 2027 donne Pro gratuitement pendant 12 mois, ou 24 avec un lien d’invitation.', 'Chaque membre reste sur Gratuit ou choisit une formule. Une inscription au plus tard le 31 janvier 2027 donne Pro gratuitement pendant 12 mois dès l’ouverture des formules. Avec un lien d’invitation, c’est 24 mois.'),
  ('is-it-free', 'es', '{answer}', 'Sí. Leer, escribir y comentar siguen siendo gratis. Si te registras a más tardar el 31 de enero de 2027, Pro es gratis durante 12 meses, o 24 con un enlace de invitación.', 'Sí. Leer, escribir y comentar siguen siendo gratis. Si te registras a más tardar el 31 de enero de 2027, Pro será gratis durante 12 meses cuando abran los planes. Con un enlace de invitación son 24 meses.'),
  ('plans-and-free-pro', 'es', '{body}', 'Dice qué plan es, por qué lo tiene la cuenta y en qué fecha termina.', 'Dice qué plan es y por qué lo tiene la cuenta.'),
  ('plans-and-free-pro', 'es', '{body}', E'- Quienes se registran con una invitación reciben Pro gratis durante 24 meses.\n- Todas las personas que se registran a más tardar el 31 de enero de 2027 lo reciben gratis durante 12 meses.\n\nPro se agrega cuando se crea la cuenta, así que no hay que escribir ningún código.', E'- Quienes se registran con una invitación reciben Pro gratis durante 24 meses cuando abran los planes.\n- Todas las personas que se registran a más tardar el 31 de enero de 2027 lo reciben gratis durante 12 meses cuando abran los planes.\n\nPro se agrega cuando se crea la cuenta, así que no hay que escribir ningún código.\n\nPro gratis empieza cuando abran los planes. Hasta entonces, todos los miembros tienen gratis todas las funciones Premium.'),
  ('plans', 'es', '{blocks,0,es,intro}', 'Regístrate a más tardar el 31 de enero de 2027: Pro gratis durante 12 meses.', 'Regístrate a más tardar el 31 de enero de 2027: Pro gratis durante 12 meses cuando abran los planes.'),
  ('plans', 'es', '{blocks,4,es,items,1,answer}', 'Cada miembro se queda en Gratis o elige un plan. Quienes se registran a más tardar el 31 de enero de 2027 tienen Pro gratis durante 12 meses, o 24 con un enlace de invitación.', 'Cada miembro se queda en Gratis o elige un plan. Quienes se registren a más tardar el 31 de enero de 2027 tendrán Pro gratis durante 12 meses cuando abran los planes. Con un enlace de invitación son 24 meses.'),
  ('is-it-free', 'it', '{answer}', 'Sì. Leggere, scrivere e commentare restano gratis. Se ti iscrivi entro il 31 gennaio 2027, Pro è gratis per 12 mesi, o per 24 con un link di invito.', 'Sì. Leggere, scrivere e commentare restano gratis. Se ti iscrivi entro il 31 gennaio 2027, Pro è gratis per 12 mesi dall’apertura dei piani. Con un link di invito i mesi sono 24.'),
  ('plans-and-free-pro', 'it', '{body}', 'Dice il nome del piano, perché l’account ce l’ha e in che data finisce.', 'Dice il nome del piano e perché l’account ce l’ha.'),
  ('plans-and-free-pro', 'it', '{body}', E'- Chi si iscrive con un invito ha Pro gratis per 24 mesi.\n- Chiunque si iscriva entro il 31 gennaio 2027 lo ha gratis per 12 mesi.\n\nPro viene aggiunto quando nasce l’account, quindi non c’è nessun codice da scrivere.', E'- Chi si iscrive con un invito ha Pro gratis per 24 mesi dall’apertura dei piani.\n- Chiunque si iscriva entro il 31 gennaio 2027 lo ha gratis per 12 mesi dall’apertura dei piani.\n\nPro viene aggiunto quando nasce l’account, quindi non c’è nessun codice da scrivere.\n\nPro gratis comincia all’apertura dei piani. Fino ad allora ogni membro ha gratis tutte le funzioni Premium.'),
  ('plans', 'it', '{blocks,0,it,intro}', 'Iscriviti entro il 31 gennaio 2027: Pro gratis per 12 mesi.', 'Iscriviti entro il 31 gennaio 2027: Pro gratis per 12 mesi dall’apertura dei piani.'),
  ('plans', 'it', '{blocks,4,it,items,1,answer}', 'Ogni membro resta su Gratis o sceglie un piano. Chi si iscrive entro il 31 gennaio 2027 ha Pro gratis per 12 mesi, o per 24 con un link di invito.', 'Ogni membro resta su Gratis o sceglie un piano. Chi si iscrive entro il 31 gennaio 2027 ha Pro gratis per 12 mesi dall’apertura dei piani. Con un link di invito i mesi sono 24.'),
  ('is-it-free', 'pt', '{answer}', 'Sim. Ler, escrever e comentar continuam grátis. Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses, ou por 24 com um link de convite.', 'Sim. Ler, escrever e comentar continuam grátis. Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses a partir da abertura dos planos. Com um link de convite, são 24 meses.'),
  ('plans-and-free-pro', 'pt', '{body}', 'Ali estão o nome do plano, por que a conta o tem e a data em que termina.', 'Ali estão o nome do plano e por que a conta o tem.'),
  ('plans-and-free-pro', 'pt', '{body}', E'- Quem cria a conta com um convite tem o Pro grátis por 24 meses.\n- Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses.\n\nO Pro entra quando a conta é criada, por isso não há código para digitar.', E'- Quem cria a conta com um convite tem o Pro grátis por 24 meses a partir da abertura dos planos.\n- Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses a partir da abertura dos planos.\n\nO Pro entra quando a conta é criada, por isso não há código para digitar.\n\nO Pro grátis começa na abertura dos planos. Até lá, cada membro tem todos os recursos Premium de graça.'),
  ('plans', 'pt', '{blocks,0,pt,intro}', 'Crie a conta até 31 de janeiro de 2027: Pro grátis por 12 meses.', 'Crie a conta até 31 de janeiro de 2027: Pro grátis por 12 meses a partir da abertura dos planos.'),
  ('plans', 'pt', '{blocks,4,pt,items,1,answer}', 'Cada membro continua no Grátis ou escolhe um plano. Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses, ou por 24 com um link de convite.', 'Cada membro continua no Grátis ou escolhe um plano. Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses a partir da abertura dos planos. Com um link de convite, são 24 meses.');

-- The plans page from 1 February 2027: the offer has ended, so its sentences go.
create temporary table words_after_the_offer (language_code text, place text[], old_text text, new_text text);
insert into words_after_the_offer (language_code, place, old_text, new_text) values
  ('sv', '{blocks,0,sv,intro}', 'Gratis förblir gratis. Premium är öppet för alla just nu. Gå med senast den 31 januari 2027 och få Pro gratis i 12 månader.', 'Gratis förblir gratis. Premium är öppet för alla just nu.'),
  ('sv', '{blocks,4,sv,items,1,answer}', 'Varje medlem stannar på Gratis eller väljer ett abonnemang. Den som går med senast den 31 januari 2027 får Pro gratis i 12 månader. Med en inbjudningslänk blir det 24 månader.', 'Varje medlem stannar på Gratis eller väljer ett abonnemang.'),
  ('nb', '{blocks,0,nb,intro}', 'Gratis forblir gratis. Premium er åpent for alle foreløpig. Bli med senest 31. januar 2027 og få Pro gratis i 12 måneder.', 'Gratis forblir gratis. Premium er åpent for alle foreløpig.'),
  ('nb', '{blocks,4,nb,items,1,answer}', 'Hvert medlem blir på Gratis eller velger et abonnement. Den som blir med senest 31. januar 2027, får Pro gratis i 12 måneder. Med en invitasjonslenke blir det 24 måneder.', 'Hvert medlem blir på Gratis eller velger et abonnement.'),
  ('da', '{blocks,0,da,intro}', 'Gratis bliver ved med at være gratis. Premium er åbent for alle lige nu. Bliv medlem senest 31. januar 2027: Pro gratis i 12 måneder.', 'Gratis bliver ved med at være gratis. Premium er åbent for alle lige nu.'),
  ('da', '{blocks,4,da,items,1,answer}', 'Hvert medlem bliver på Gratis eller vælger et abonnement. Medlemmer, der er kommet til senest 31. januar 2027, får Pro gratis i 12 måneder, eller i 24 med et invitationslink.', 'Hvert medlem bliver på Gratis eller vælger et abonnement.'),
  ('de', '{blocks,0,de,intro}', 'Kostenlos bleibt kostenlos. Premium ist im Moment für alle offen. Werde bis zum 31. Januar 2027 Mitglied: Pro für 12 Monate kostenlos.', 'Kostenlos bleibt kostenlos. Premium ist im Moment für alle offen.'),
  ('de', '{blocks,4,de,items,1,answer}', 'Jedes Mitglied bleibt bei Kostenlos oder wählt einen Tarif. Wer bis zum 31. Januar 2027 Mitglied wird, bekommt Pro 12 Monate kostenlos, mit einem Einladungslink 24 Monate.', 'Jedes Mitglied bleibt bei Kostenlos oder wählt einen Tarif.'),
  ('fr', '{blocks,0,fr,intro}', 'Gratuit reste gratuit. Premium est ouvert à tout le monde pour le moment. Inscription au plus tard le 31 janvier 2027 : Pro gratuit pendant 12 mois.', 'Gratuit reste gratuit. Premium est ouvert à tout le monde pour le moment.'),
  ('fr', '{blocks,4,fr,items,1,answer}', 'Chaque membre reste sur Gratuit ou choisit une formule. Une inscription au plus tard le 31 janvier 2027 donne Pro gratuitement pendant 12 mois, ou 24 avec un lien d’invitation.', 'Chaque membre reste sur Gratuit ou choisit une formule.'),
  ('es', '{blocks,0,es,intro}', 'Lo gratis sigue siendo gratis. Por ahora, Premium está abierto para todos. Regístrate a más tardar el 31 de enero de 2027: Pro gratis durante 12 meses.', 'Lo gratis sigue siendo gratis. Por ahora, Premium está abierto para todos.'),
  ('es', '{blocks,4,es,items,1,answer}', 'Cada miembro se queda en Gratis o elige un plan. Quienes se registran a más tardar el 31 de enero de 2027 tienen Pro gratis durante 12 meses, o 24 con un enlace de invitación.', 'Cada miembro se queda en Gratis o elige un plan.'),
  ('it', '{blocks,0,it,intro}', 'Gratis resta gratis. Per ora Premium è aperto a tutti. Iscriviti entro il 31 gennaio 2027: Pro gratis per 12 mesi.', 'Gratis resta gratis. Per ora Premium è aperto a tutti.'),
  ('it', '{blocks,4,it,items,1,answer}', 'Ogni membro resta su Gratis o sceglie un piano. Chi si iscrive entro il 31 gennaio 2027 ha Pro gratis per 12 mesi, o per 24 con un link di invito.', 'Ogni membro resta su Gratis o sceglie un piano.'),
  ('pt', '{blocks,0,pt,intro}', 'O Grátis continua grátis. O Premium está aberto a todos por enquanto. Crie a conta até 31 de janeiro de 2027: Pro grátis por 12 meses.', 'O Grátis continua grátis. O Premium está aberto a todos por enquanto.'),
  ('pt', '{blocks,4,pt,items,1,answer}', 'Cada membro continua no Grátis ou escolhe um plano. Quem cria a conta até 31 de janeiro de 2027 tem o Pro grátis por 12 meses, ou por 24 com um link de convite.', 'Cada membro continua no Grátis ou escolhe um plano.');

create temporary table answers_after_the_offer (language_code text, answer text);
insert into answers_after_the_offer (language_code, answer) values
  ('sv', 'Ja. Att läsa, skriva och kommentera är och förblir gratis. Tills abonnemangen startar får alla medlemmar alla funktioner i Premium gratis.'),
  ('nb', 'Ja. Å lese, skrive og kommentere er gratis og fortsetter å være det. Til abonnementene starter, får alle medlemmer alle funksjonene i Premium gratis.'),
  ('da', 'Ja. Det er og bliver gratis at læse, skrive og kommentere. Indtil abonnementerne begynder, får alle medlemmer alle funktioner i Premium gratis.'),
  ('de', 'Ja. Lesen, Schreiben und Kommentieren bleiben kostenlos. Bis die Tarife starten, haben alle Mitglieder alle Premium-Funktionen kostenlos.'),
  ('fr', 'Oui. Lire, écrire et commenter restent gratuits. Tant que les formules n’ont pas commencé, chaque membre a gratuitement toutes les fonctions de Premium.'),
  ('es', 'Sí. Leer, escribir y comentar siguen siendo gratis. Hasta que empiecen los planes, todos los miembros tienen gratis todas las funciones de Premium.'),
  ('it', 'Sì. Leggere, scrivere e commentare restano gratis. Finché i piani non partono, ogni membro ha gratis tutte le funzioni di Premium.'),
  ('pt', 'Sim. Ler, escrever e comentar continuam grátis. Até os planos começarem, cada membro tem todos os recursos do Premium grátis.');

create temporary table offer_lines (placement text, language_code text, old_words text, new_words text);
insert into offer_lines (placement, language_code, old_words, new_words) values
  ('join_prompt', 'en', 'Join by 31 January 2027: Pro free for 12 months.', 'Join by 31 January 2027: Pro free for 12 months once plans open.'),
  ('offer_banner', 'en', 'Join by 31 January 2027: Pro free for 12 months.', 'Join by 31 January 2027: Pro free for 12 months once plans open.'),
  ('join_prompt', 'ro', 'Intră până pe 31 ianuarie 2027: Pro gratuit 12 luni.', 'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni de la deschiderea planurilor.'),
  ('offer_banner', 'ro', 'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni.', 'Înscrie-te până pe 31 ianuarie 2027: Pro gratuit 12 luni de la deschiderea planurilor.'),
  ('join_prompt', 'sv', 'Gå med senast 31 januari 2027: Pro gratis i 12 månader.', 'Gå med senast 31 januari 2027: Pro gratis i 12 månader när abonnemangen öppnar.'),
  ('offer_banner', 'sv', 'Gå med senast 31 januari 2027: Pro gratis i 12 månader.', 'Gå med senast 31 januari 2027: Pro gratis i 12 månader när abonnemangen öppnar.'),
  ('join_prompt', 'nb', 'Bli med senest 31. januar 2027: Pro gratis i 12 måneder.', 'Bli med senest 31. januar 2027: Pro gratis i 12 måneder når abonnementene åpner.'),
  ('offer_banner', 'nb', 'Bli med senest 31. januar 2027: Pro gratis i 12 måneder.', 'Bli med senest 31. januar 2027: Pro gratis i 12 måneder når abonnementene åpner.'),
  ('join_prompt', 'da', 'Bliv medlem senest den 31. januar 2027: Pro gratis i 12 måneder.', 'Bliv medlem senest den 31. januar 2027: Pro gratis i 12 måneder, når abonnementerne åbner.'),
  ('offer_banner', 'da', 'Bliv medlem senest den 31. januar 2027: Pro gratis i 12 måneder.', 'Bliv medlem senest den 31. januar 2027: Pro gratis i 12 måneder, når abonnementerne åbner.'),
  ('join_prompt', 'de', 'Bis 31. Januar 2027 Mitglied werden: 12 Monate Pro kostenlos.', 'Bis 31. Januar 2027 Mitglied werden: 12 Monate Pro kostenlos, sobald die Tarife starten.'),
  ('offer_banner', 'de', 'Bis 31. Januar 2027 Mitglied werden: 12 Monate Pro kostenlos.', 'Bis 31. Januar 2027 Mitglied werden: 12 Monate Pro kostenlos, sobald die Tarife starten.'),
  ('join_prompt', 'fr', 'Inscris-toi au plus tard le 31 janvier 2027 : Pro gratuit pendant 12 mois.', 'Inscris-toi au plus tard le 31 janvier 2027 : Pro gratuit pendant 12 mois dès l’ouverture des formules.'),
  ('offer_banner', 'fr', 'Inscris-toi au plus tard le 31 janvier 2027 : Pro gratuit pendant 12 mois.', 'Inscris-toi au plus tard le 31 janvier 2027 : Pro gratuit pendant 12 mois dès l’ouverture des formules.'),
  ('join_prompt', 'es', 'Regístrate antes del 1 de febrero de 2027: Pro gratis durante 12 meses.', 'Regístrate antes del 1 de febrero de 2027: Pro gratis durante 12 meses cuando abran los planes.'),
  ('offer_banner', 'es', 'Regístrate antes del 1 de febrero de 2027: Pro gratis durante 12 meses.', 'Regístrate antes del 1 de febrero de 2027: Pro gratis durante 12 meses cuando abran los planes.'),
  ('join_prompt', 'it', 'Iscriviti entro il 31 gennaio 2027: Pro gratis per 12 mesi.', 'Iscriviti entro il 31 gennaio 2027: Pro gratis per 12 mesi dall’apertura dei piani.'),
  ('offer_banner', 'it', 'Iscriviti entro il 31 gennaio 2027: Pro gratis per 12 mesi.', 'Iscriviti entro il 31 gennaio 2027: Pro gratis per 12 mesi dall’apertura dei piani.'),
  ('join_prompt', 'pt', 'Crie a conta até 31 de janeiro de 2027: Pro grátis por 12 meses.', 'Crie a conta até 31 de janeiro de 2027: Pro grátis por 12 meses a partir da abertura dos planos.'),
  ('offer_banner', 'pt', 'Crie a conta até 31 de janeiro de 2027: Pro grátis por 12 meses.', 'Crie a conta até 31 de janeiro de 2027: Pro grátis por 12 meses a partir da abertura dos planos.');

/**
 * Puts the new words of one entry into a page's content.
 * Inputs: the content, the entry and one language (null for a page that holds every language).
 * Returns: the content with each old text replaced where it is still there.
 */
create function pg_temp.with_new_words(content jsonb, wanted_entry text, wanted_language text)
returns jsonb
language plpgsql
as $$
declare
  words record;
  new_content jsonb := content;
begin
  for words in
    select * from free_pro_words
    where free_pro_words.entry = wanted_entry
      and (wanted_language is null or free_pro_words.language_code = wanted_language)
  loop
    if strpos(new_content #>> words.place, words.old_text) > 0 then
      new_content := jsonb_set(new_content, words.place,
        to_jsonb(replace(new_content #>> words.place, words.old_text, words.new_text)));
    end if;
  end loop;
  return new_content;
end;
$$;

-- 4a. The offer lines (home banner, closing line and join prompt).
update public.join_prompt_promotions as promotions
set words = offer_lines.new_words
from offer_lines
where promotions.placement = offer_lines.placement
  and promotions.language_code = offer_lines.language_code
  and promotions.words = offer_lines.old_words;

-- 4b. "Is it free?" and the Help page about plans, as they are live today.
do $$
declare
  live_row public.cms_versions;
  new_content jsonb;
  content_problems text[];
begin
  for live_row in
    select * from public.cms_live_versions('question') as live where live.entry_key = 'is-it-free'
    union all
    select * from public.cms_live_versions('help_page') as live where live.entry_key = 'plans-and-free-pro'
  loop
    new_content := pg_temp.with_new_words(live_row.content, live_row.entry_key, live_row.language_code);
    if new_content = live_row.content then
      continue;
    end if;
    -- A seeded version (no staff author) changes where it stands; a version that staff published
    -- stays in the history and a new one goes on top.
    if live_row.user_id is null then
      update public.cms_versions set content = new_content where id = live_row.id;
    else
      insert into public.cms_versions
        (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
      values (live_row.content_kind, live_row.entry_key, live_row.market_code,
        live_row.language_code, new_content, 'published', public.romania_today(), clock_timestamp());
    end if;
    -- The same checks as Publish; a problem stops the release.
    live_row.content := new_content;
    content_problems := public.cms_content_problems(live_row);
    if cardinality(content_problems) > 0 then
      raise exception '% in % has problems: %', live_row.entry_key, live_row.language_code, content_problems
        using errcode = 'check_violation';
    end if;
  end loop;
end;
$$;

-- 4c. From 1 February 2027 nobody new can take the offer, so "Is it free?" stops naming it. English
-- and Romanian had this version already; the eight other languages get theirs here.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select live.content_kind, live.entry_key, live.market_code, live.language_code,
  live.content || jsonb_build_object('answer', answers.answer), 'published', date '2027-02-01', clock_timestamp()
from public.cms_live_versions('question') as live
join answers_after_the_offer as answers on answers.language_code = live.language_code
where live.entry_key = 'is-it-free'
  and not exists (
    select 1 from public.cms_versions as later
    where later.content_kind = live.content_kind and later.entry_key = live.entry_key
      and later.market_code is not distinct from live.market_code
      and later.language_code = live.language_code and later.show_from = date '2027-02-01');

-- 4d. The plans page: the live version, and the version that starts on 1 February 2027.
do $$
declare
  version_row public.landing_page_versions;
  page_type text;
  words record;
  new_content jsonb;
  content_problems text[];
begin
  for version_row in
    select * from (
      (select versions.* from public.landing_page_versions as versions
       join public.landing_pages as pages on pages.id = versions.page_id
       where pages.slug = 'plans' and versions.status = 'published'
         and versions.show_from <= public.romania_today()
       order by versions.show_from desc, versions.published_at desc limit 1)
      union
      (select versions.* from public.landing_page_versions as versions
       join public.landing_pages as pages on pages.id = versions.page_id
       where pages.slug = 'plans' and versions.status = 'published'
         and versions.show_from = date '2027-02-01'
       order by versions.published_at desc limit 1)
    ) as live_and_february
  loop
    new_content := version_row.content;
    -- The February version first loses the offer in the eight languages that still have it.
    if version_row.show_from = date '2027-02-01' then
      for words in select * from words_after_the_offer loop
        if new_content #>> words.place = words.old_text then
          new_content := jsonb_set(new_content, words.place, to_jsonb(words.new_text));
        end if;
      end loop;
    end if;
    new_content := pg_temp.with_new_words(new_content, 'plans', null);
    if new_content = version_row.content then
      continue;
    end if;
    if version_row.user_id is null then
      update public.landing_page_versions set content = new_content where id = version_row.id;
    else
      insert into public.landing_page_versions
        (page_id, content, status, show_from, take_down_on, published_at, languages)
      values (version_row.page_id, new_content, 'published', version_row.show_from,
        version_row.take_down_on, clock_timestamp(), version_row.languages);
    end if;
    select pages.page_type into page_type from public.landing_pages as pages where pages.id = version_row.page_id;
    content_problems := public.landing_page_problems(page_type, new_content);
    if cardinality(content_problems) > 0 then
      raise exception 'The plans page has problems: %', content_problems using errcode = 'check_violation';
    end if;
  end loop;
end;
$$;

-- 4e. The ready answer that support sends about free Pro (it exists in English and Romanian).
update public.support_canned_replies
set body_en = replace(body_en,
    'People who join through an invitation get Pro free for 24 months. Everyone else who joins by 31 January 2027 gets it free for 12 months. Pro is added when the account is made, so there is no code to type. Open Settings and find Plan to see the plan and the date it ends.',
    'People who join through an invitation get Pro free for 24 months once plans open. Everyone else who joins by 31 January 2027 gets it free for 12 months once plans open. Until then, every member gets every Premium feature free. Pro is added when the account is made, so there is no code to type. Open Settings and find Plan to see the plan.'),
  body_ro = replace(body_ro,
    'Cine intră printr-o invitație primește Pro gratuit 24 de luni. Oricine altcineva se alătură până la 31 ianuarie 2027 îl primește gratuit 12 luni. Pro se adaugă la crearea contului, deci nu ai de scris niciun cod. Deschide Setări și găsește Plan ca să vezi planul și data la care se termină.',
    'Cine intră printr-o invitație primește Pro gratuit 24 de luni de la deschiderea planurilor. Oricine altcineva se alătură până la 31 ianuarie 2027 îl primește gratuit 12 luni de la deschiderea planurilor. Până atunci, fiecare membru primește gratuit toate funcțiile Premium. Pro se adaugă la crearea contului, deci nu ai de scris niciun cod. Deschide Setări și găsește Plan ca să vezi planul.')
where title = 'Free Pro' and deleted_at is null;

drop table free_pro_words, words_after_the_offer, answers_after_the_offer, offer_lines;
