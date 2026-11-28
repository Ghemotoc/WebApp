-- Staging top-up: one writing prompt on the Writers' hub and one featured classic on Read, for
-- the invited-adults trial (Robert, design audit doc, 28 Nov 2026: "A prompt, yes. A featured
-- story, yes. The other ones, no."). The contest, live sessions and writer of the week stay empty.
--
-- What it does:
--   1. stops unless this is a local or staging database (the seed personas exist);
--   2. adds the prompt of the week (writing_prompts, GAPS-12c), starting today, unless a live
--      prompt already covers today;
--   3. puts Eminescu's "Luceafărul" in Featured this week (featured_picks, S1-E5-10) at place 1,
--      unless something is already featured;
--   4. writes both changes to the audit log in the owner account's name, as Staff screens do.
-- Rules (supabase/staging-topups/README.md): safe to run twice (each step checks first); adds no
-- accounts; never production (step 1).
-- How to check it worked: the last query shows one prompt and one featured story.
begin;

-- 1. Never production: the 16 seed personas exist only on local and staging databases.
do $$
begin
  if (select count(*) from auth.users where email like '%@personas.test') < 16 then
    raise exception 'This top-up is for local and staging databases only: the 16 seed personas are missing.';
  end if;
end;
$$;

do $$
declare
  owner_id uuid;
  prompt_id uuid;
  classic_id uuid;
begin
  -- The owner account stands in as the staff member who makes both changes.
  select staff_roles.user_id into owner_id from public.staff_roles
  where staff_roles.role = 'owner' order by staff_roles.created_at limit 1;
  if owner_id is null then
    raise exception 'No owner account was found in staff_roles.';
  end if;

  -- 2. The prompt of the week, in Romanian and English (ș and ț with the comma below).
  if not exists (select 1 from public.writing_prompts
                 where writing_prompts.deleted_at is null and writing_prompts.starts_on <= current_date
                   and writing_prompts.starts_on > current_date - 7) then
    insert into public.writing_prompts (prompt_ro, prompt_en, starts_on, updated_by_user_id)
    values ('Scrie o scenă în care cineva deschide o scrisoare care nu i-a fost niciodată destinată.',
            'Write a scene in which someone opens a letter that was never meant for them.',
            current_date, owner_id)
    returning writing_prompts.id into prompt_id;
    insert into public.audit_log (user_id, action, target_type, target_id, reason)
    values (owner_id, 'writing_prompt.saved', 'writing_prompts', prompt_id::text,
            'Trial prompt of the week (Robert, 28 Nov 2026)');
  end if;

  -- 3. One featured classic, only when nothing is featured yet.
  if not exists (select 1 from public.featured_picks where featured_picks.removed_at is null) then
    select stories.id into classic_id from public.stories
    join public.classic_works on classic_works.story_id = stories.id
    where stories.title = 'Luceafărul' and stories.deleted_at is null
      and stories.first_published_at is not null
    order by stories.created_at
    limit 1;
    if classic_id is null then
      raise exception 'Luceafărul is not live on this database.';
    end if;
    insert into public.featured_picks (story_id, position, user_id) values (classic_id, 1, owner_id);
    insert into public.audit_log (user_id, action, target_type, target_id, reason)
    values (owner_id, 'featured.picks_set', 'featured_picks', null,
            'Trial featured story: Luceafărul (Robert, 28 Nov 2026)');
  end if;
end;
$$;

commit;

-- 4. The check: one prompt covering today and one featured story.
select
  (select count(*) from public.writing_prompts
   where deleted_at is null and starts_on <= current_date and starts_on > current_date - 7) as prompts,
  (select count(*) from public.featured_picks where removed_at is null) as featured;
