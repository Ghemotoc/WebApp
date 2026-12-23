/**
 * S1-E15-08 (FIRST-PIECES-1): first pieces nobody has commented on yet, on Staff › Metrics.
 *
 * Why: a writer whose first piece meets silence rarely publishes a second. The list tells staff
 * which first pieces still wait, so that a member can be the first to answer.
 * What it does: one function for the owner and admins. It lists what a visitor can open already:
 * the titles, the writer's public name, when it came out and the parts of its address. No user
 * ID, email, date of birth, age or rating. It stores nothing.
 * Who calls it: src/features/staff/api/firstPieces.ts.
 * What it calls: member_pieces() and first_outside_comment_at() (S1-E15-07).
 * Test: supabase/tests/database/604-first-pieces-waiting.test.sql.
 */

/**
 * admin_first_pieces_waiting: members' first pieces from the last 14 days with no comment by
 * another member, longest wait first.
 * Inputs: none.
 * Returns: {total, pieces: [{story_title, chapter_title (null when it has none), story_slug,
 *   chapter_code, writer_name (the pen name, or @username), published_at}]}, 100 pieces at most;
 *   total counts every piece that waits.
 * Left out: works only some people can open and what staff hid or removed (member_pieces()),
 *   accounts that don't count as members, closed ones included, and works nobody can comment on
 *   now: comments off, or paused by the writer (CALM-8).
 * Raises: 42501 for anyone but the owner and admins in a staff session.
 */
create function public.admin_first_pieces_waiting()
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  -- Step 1: owner and admins only (architecture 1.8.3), as the page's other numbers.
  if not public.may_see_march_numbers() then
    raise exception 'Only the owner and admins can see the first pieces.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  return (
    -- Step 2: the first pieces that are new enough, open to comments and still without one.
    with waiting as (
      select pieces.published_at, chapters.published_title, chapters.code, stories.slug,
        -- A title staff hid shows as hidden here too (S1-E11-08).
        case when stories.title_hidden_at is null then stories.title
             else public.hidden_title_marker(stories.language_code) end as story_title,
        coalesce(nullif(btrim(profiles.pen_name), ''), '@' || profiles.handle) as writer_name
      from public.member_pieces() as pieces
      join public.chapters on chapters.id = pieces.chapter_id
      join public.stories on stories.id = pieces.story_id
      join public.profiles on profiles.id = pieces.member_id
      where pieces.place = 1
        and pieces.published_at > now() - interval '14 days'
        and stories.comments_enabled
        and public.running_comment_pause(stories) is null
        and public.first_outside_comment_at(pieces.chapter_id, pieces.member_id) is null
    ),
    -- Step 3: at most 100 of them, so the page stays short however many there are.
    listed as (select * from waiting order by published_at, code limit 100)
    select jsonb_build_object(
      'total', (select count(*) from waiting),
      'pieces', coalesce(jsonb_agg(jsonb_build_object(
        'story_title', story_title, 'chapter_title', nullif(btrim(published_title), ''),
        'story_slug', slug, 'chapter_code', code,
        'writer_name', writer_name, 'published_at', published_at) order by published_at, code), '[]'::jsonb))
    from listed);
end;
$$;
comment on function public.admin_first_pieces_waiting() is
  'Staff Metrics: members'' first pieces from the last 14 days without a comment by another member, for the owner and admins (S1-E15-08).';
revoke execute on function public.admin_first_pieces_waiting() from public, anon;
grant execute on function public.admin_first_pieces_waiting() to authenticated;
