-- s1_e11_54_saved_views: each staff member's own named views of a staff list.
--
-- Story: S1-E11-54, saved views (STAFF-6; staff redesign approved by Robert, 27 Nov 2026): on a
--   staff list, "Save view" with a name keeps the filters as a tab only that person sees; they
--   can rename it or delete it ("Deleted. Undo"). Every list also starts with two shared views
--   (the queue: "Open" and "Claimed by me"), which live in the code, not here.
-- What it adds: staff_preferences.saved_views, an object of list names, each a list of at most 20
--   views {id, name, filters}, where filters holds the list's own choices as short texts. A check
--   keeps the shape small and known. The row's existing policies (S1-E11-42) already let a staff
--   member read and change only their own row in a staff session, so no new policy is needed;
--   the table's grants already cover the new column.
-- Who calls it: src/features/staff/api/staffPreferences.ts (fetchSavedViews, saveSavedViews),
--   through hooks/useSavedViews.ts, from components/list/SavedViewTabs.tsx.
-- No personal data: the filters are choices such as a tier or a status. A queue view may keep
--   a typed search (a case reference or a username); it stays in the staff member's own row,
--   which nobody else can read, and goes when they delete the view.

/**
 * one_saved_view_is_valid: whether one saved view has the shape SavedViewTabs writes.
 *
 * Inputs: the view.
 * Returns: true for an object with an id of 1 to 40 plain characters, a name of 1 to 60
 *   characters and a filters object of at most 20 short texts (at most 100 characters each).
 * Errors: none.
 * Where it fits: saved_views_are_valid(), for each view of each list.
 */
create function public.one_saved_view_is_valid(saved_view jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select case when jsonb_typeof(saved_view) <> 'object' then false else
    -- Step 1: an id the page made, and a name the person typed.
    coalesce(saved_view ->> 'id' ~ '^[a-z0-9-]{1,40}$', false)
    and length(coalesce(saved_view ->> 'name', '')) between 1 and 60
    -- Step 2: the filters are an object; CASE keeps the object steps off anything else.
    and case when jsonb_typeof(saved_view -> 'filters') is distinct from 'object' then false else
      (select count(*) from jsonb_object_keys(saved_view -> 'filters')) <= 20
      and coalesce((
        select bool_and(filter.key ~ '^[a-zA-Z0-9_]{1,40}$'
          and jsonb_typeof(filter.value) = 'string'
          and length(filter.value #>> '{}') <= 100)
        from jsonb_each(saved_view -> 'filters') as filter), true)
    end
  end;
$$;
comment on function public.one_saved_view_is_valid(jsonb) is
  'Internal: true when one saved staff list view has the shape the list pages write (S1-E11-54).';

/**
 * saved_views_are_valid: whether a person's saved views have the shape the list pages write.
 *
 * Inputs: the object.
 * Returns: true for an object whose keys are known staff lists, each an array of at most 20
 *   views that pass one_saved_view_is_valid().
 * Errors: none.
 * Where it fits: the check on staff_preferences.saved_views.
 */
create function public.saved_views_are_valid(views jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select jsonb_typeof(views) = 'object'
    and coalesce((
      select bool_and(
        -- Step 1: each key is a staff list that offers views.
        list.key in ('queue', 'accounts', 'stories', 'tickets', 'data_requests', 'mail')
        -- Step 2: each list holds at most 20 views, each of the right shape.
        and case when jsonb_typeof(list.value) <> 'array' then false else
          jsonb_array_length(list.value) <= 20
          and coalesce((
            select bool_and(public.one_saved_view_is_valid(saved_view))
            from jsonb_array_elements(list.value) as saved_view), true)
        end)
      from jsonb_each(views) as list), true);
$$;
comment on function public.saved_views_are_valid(jsonb) is
  'Internal: true when a staff member''s saved list views have the shape the list pages write (S1-E11-54).';

alter table public.staff_preferences
  add column saved_views jsonb not null default '{}'::jsonb,
  add constraint staff_preferences_saved_views_shape
    check (public.saved_views_are_valid(saved_views));

comment on column public.staff_preferences.saved_views is
  'This staff member''s own named views of staff lists: {list: [{id, name, filters}]}, at most 20 a list; shared views live in the code (S1-E11-54).';

comment on table public.staff_preferences is
  'kind: staff. One staff member''s side menu pins (at most 6), the last 8 records they opened, kind and ID only (recent records are forgotten after 30 days, S1-E11-42), whether the queue''s keyboard keys are on (S1-E11-46), which record page sections they keep open (S1-E11-48) and their own saved list views (S1-E11-54).';
