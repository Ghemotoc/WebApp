-- s1_e17_41_change_relationship: a writer changes a relationship in the Story Atlas instead of
-- deleting it and typing it again (story S1-E17-41, asked for by Robert on 31 December 2026).
--
-- Why: the list offered only Delete. To turn "Ana is the friend of Vali" into "Ana loves Vali", a
-- writer deleted the row and typed the note, "Keep private" and "Readers see it from" again.
-- What changes: one new function. No table changes and no row is rewritten.
-- Who calls it: src/features/atlas/api/characters.ts (changeRelationship), for Change and for its
-- Undo, which is the same call with the old values. The apps follow later.

/**
 * change_character_relationship: changes how two of the caller's characters are connected.
 * Inputs: relationship_id; first_character_id, which of its two characters the sentence starts
 *   with (the direction); then the type, the labels, the note and the cousin's degree, as
 *   add_character_relationship() takes them.
 * Allows: only the writer of the relationship, while the story of both characters is there.
 * Keeps: the two characters, "Keep private", the chapter it waits for, its story, its series and
 *   its place in the list.
 * Returns: { outcome: 'ok' }, or { outcome: 'not_found' } for a relationship that isn't the
 *   caller's, one that is gone, or a first character that isn't one of its two.
 * Errors: insufficient_privilege when signed out; check_violation with hint already_there when the
 *   same relationship is recorded already; check_violation from the table's own checks for a
 *   custom type with no label, a cousin with no degree or a note over 1,000 characters.
 */
create function public.change_character_relationship(
  relationship_id uuid,
  first_character_id uuid,
  relationship_kind text,
  custom_label text,
  note text,
  reverse_label text default '',
  cousin_degree integer default null,
  cousin_removed integer default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  link public.story_character_relationships;
  second_character_id uuid;
  is_custom boolean := relationship_kind = 'custom';
  is_cousin boolean := relationship_kind = 'cousin_of';
  -- The types that say the same thing from both sides, as add_character_relationship() has them.
  reads_both_ways boolean := relationship_kind in
    ('sibling_of', 'partner_of', 'cousin_of', 'friend_of', 'ally_of', 'enemy_of');
begin
  -- Step 1: a signed-in writer and their own relationship, between two characters still theirs.
  if (select auth.uid()) is null then
    raise exception 'Sign in to change your characters.' using errcode = 'insufficient_privilege';
  end if;
  select * into link from public.story_character_relationships as links
  where links.id = relationship_id and links.user_id = (select auth.uid());
  if link.id is null
     or (public.my_story_character(link.from_character_id)).id is null
     or (public.my_story_character(link.to_character_id)).id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 2: the direction. The sentence starts with one of the same two characters.
  if first_character_id = link.from_character_id then
    second_character_id := link.to_character_id;
  elsif first_character_id = link.to_character_id then
    second_character_id := link.from_character_id;
  else
    return jsonb_build_object('outcome', 'not_found');
  end if;
  -- Step 3: the same lock and the same "recorded once" rule as add_character_relationship(). The
  -- relationship being changed doesn't count as its own double.
  perform pg_advisory_xact_lock(hashtext('story_character_relationships:' || link.story_id));
  if not is_custom and exists (
    select 1 from public.story_character_relationships as existing
    where existing.kind = relationship_kind
      and existing.id <> link.id
      and ((existing.from_character_id = first_character_id and existing.to_character_id = second_character_id)
        or (reads_both_ways
            and existing.from_character_id = second_character_id and existing.to_character_id = first_character_id))
  ) then
    raise exception 'That relationship is already there.'
      using errcode = 'check_violation', hint = 'already_there';
  end if;
  -- Step 4: the change; values that don't belong to the type are dropped, and the table's checks
  -- refuse the rest. The columns that aren't named here stay as they were.
  update public.story_character_relationships as links set
    from_character_id = first_character_id,
    to_character_id = second_character_id,
    kind = relationship_kind,
    custom_label = case when is_custom
      then btrim(coalesce(change_character_relationship.custom_label, '')) else '' end,
    reverse_label = case when is_custom
      then btrim(coalesce(change_character_relationship.reverse_label, '')) else '' end,
    note = btrim(coalesce(change_character_relationship.note, '')),
    cousin_degree = case when is_cousin then change_character_relationship.cousin_degree end,
    cousin_removed = case when is_cousin
      then coalesce(change_character_relationship.cousin_removed, 0) end
  where links.id = link.id;
  -- Step 5: deleted in another tab between step 1 and here: say so instead of "ok".
  if not found then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  return jsonb_build_object('outcome', 'ok');
end;
$$;

comment on function public.change_character_relationship(uuid, uuid, text, text, text, text, integer, integer) is
  'Changes the type, direction, labels and note of one of the caller''s relationships between characters, and nothing else about it, so a writer need not delete it and type it again. Only its writer may; the same relationship a second time is refused (S1-E17-41).';

revoke execute on function public.change_character_relationship(uuid, uuid, text, text, text, text, integer, integer)
  from public, anon;
grant execute on function public.change_character_relationship(uuid, uuid, text, text, text, text, integer, integer)
  to authenticated;
