/**
 * ADULT-18b (story S1-E10-17): Adult work that writers under 18 published before the rule.
 *
 * Why: Robert, 22 Dec 2026, 23:36 UTC: "Only over-18s can access it. Anybody under 18 cannot." and
 * 23:43 UTC, his yes to the line in the Terms (Ratings, 20270205101324): "only members of 18 and over
 * can read or publish Adult stories". ADULT-18a (20270205101322) stopped new choices; this file covers
 * what was already out.
 *
 * What it does:
 * - an 18+ story by a writer known to be under 18 becomes private, so only its writer opens it;
 * - a chapter that is 18+ by itself, in a story with a lower rating, opens only for its writer;
 * - the writer gets a statement of reasons for each one, with the button to appeal (DSA art. 17 and
 *   art. 20). It says that the site decided this by itself, because no person did;
 * - the same happens later when a date of birth, or an age check, shows that a writer is under 18.
 * No word, rating or date is changed and nothing is deleted. An unknown age changes nothing here.
 * Classics are outside the rule (writer_may_give_rating()).
 *
 * Who calls it: this file once, and the trigger on profiles afterwards.
 * Undo: drop the trigger profiles_close_adult_work, put back the three functions of section 1 from
 * 20270205101320, then give each story its earlier visibility from the audit log
 * (action 'story.adult_closed_under_18', before_values ->> 'visibility').
 */

/* ---------- 1. A chapter that is 18+ by itself ---------- */

/**
 * writer_is_known_under_18: whether the site knows that a member is under 18.
 * Input: writer_id. Returns: true from a date or year of birth, or an age check; false when the age
 *   isn't known, for staff and for the classics account.
 * Internal: own_rated_chapter_opens() and close_adult_work_of().
 */
create function public.writer_is_known_under_18(writer_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.age_band_of(writer_id) in ('under_13', '13_to_15', '16_to_17')
    -- The classics account and any other owner the rule doesn't cover (ADULT-18a).
    and not public.writer_may_give_rating(writer_id, '18_plus');
$$;

comment on function public.writer_is_known_under_18(uuid) is
  'Internal: whether the site knows a member is under 18; an unknown age is false (ADULT-18b).';
revoke execute on function public.writer_is_known_under_18(uuid) from public, anon, authenticated;

/**
 * own_rated_chapter_opens: whether a chapter with a rating of its own opens for this caller.
 * Input: own_rating, the chapter's own rating; writer_id, who wrote it. Returns: true for the
 *   writer, and for a reader the rating suits; an 18+ chapter by a writer known to be under 18
 *   opens for nobody else (Robert, 22 Dec 2026, 23:36 UTC).
 * Internal: chapter_is_readable(), readable_chapter_ids() and browse_stories(), which ask only
 *   about a chapter that has a rating of its own.
 */
create function public.own_rated_chapter_opens(own_rating public.story_rating, writer_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select writer_id is not distinct from (select auth.uid())
    or (public.visitor_may_open_rating(own_rating)
        and (own_rating <> '18_plus' or not public.writer_is_known_under_18(writer_id)));
$$;

comment on function public.own_rated_chapter_opens(public.story_rating, uuid) is
  'Internal: whether a chapter with its own rating opens for the caller; an 18+ one by a writer under 18 only for its writer (ADULT-18b).';
revoke execute on function public.own_rated_chapter_opens(public.story_rating, uuid) from public, anon, authenticated;

/** chapter_is_readable: whether the caller may open a chapter (TRANSLATE-1a, SPEED-1). New in
 *  ADULT-18b: its own rating is asked through own_rated_chapter_opens(). */
create or replace function public.chapter_is_readable(chapter_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $$
  select exists (
    select 1
    from public.chapters
    join public.stories on stories.id = chapters.story_id
    where chapters.id = chapter_id
      and chapters.status = 'published'
      and chapters.deleted_at is null
      and stories.deleted_at is null
      -- is_moderated_away() for the chapter and its story, as one look at the index (SPEED-1).
      and not exists (
        select 1 from public.moderated_items
        where moderated_items.restored_at is null
          and ((moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id)
               or (moderated_items.item_type = 'story' and moderated_items.item_id = stories.id)))
      -- S1-E8-11: a story shared only with a class opens only for its writer and that class.
      -- SPEED-1: most stories are for everyone, so the function is asked only about the others.
      and (not stories.class_only
           or public.story_class_allows(stories.class_only, stories.class_space_id, stories.user_id))
      -- NEW-1: a private story opens only for its writer.
      and (stories.visibility = 'public'
           or public.story_visibility_allows(stories.visibility, stories.user_id))
      -- TRANSLATE-1a: a translated chapter can be read only while the chapter it translates can.
      and (chapters.translation_of_chapter_id is null
           or public.chapter_is_readable(chapters.translation_of_chapter_id))
      -- NEWLOOK-7b (board D15): a poem rated above its book, only for readers its rating suits.
      -- ADULT-18b: an 18+ one by a writer under 18 opens only for its writer.
      and (chapters.own_rating is null
           or public.own_rated_chapter_opens(chapters.own_rating, chapters.user_id))
  );
$$;

/** readable_chapter_ids: the chapters of a story the caller may open (SPEED-1). New in ADULT-18b:
 *  the same question as chapter_is_readable() for a chapter with its own rating. */
create or replace function public.readable_chapter_ids(target_story_id uuid)
 RETURNS TABLE(chapter_id uuid)
 LANGUAGE sql
 STABLE SECURITY DEFINER ROWS 12
 SET search_path TO ''
AS $$
  select chapters.id
  from public.stories
  join public.chapters on chapters.story_id = stories.id
  where stories.id = target_story_id
    -- Step 1: the story: not deleted or moderated, and open to this caller.
    and stories.deleted_at is null
    and not exists (
      select 1 from public.moderated_items
      where moderated_items.item_type = 'story' and moderated_items.item_id = stories.id
        and moderated_items.restored_at is null)
    and (not stories.class_only
         or public.story_class_allows(stories.class_only, stories.class_space_id, stories.user_id))
    and (stories.visibility = 'public'
         or public.story_visibility_allows(stories.visibility, stories.user_id))
    -- Step 2: each chapter: published, not deleted or moderated.
    and chapters.status = 'published'
    and chapters.deleted_at is null
    and not exists (
      select 1 from public.moderated_items
      where moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id
        and moderated_items.restored_at is null)
    -- Step 3: a translated chapter only while its original can be read; a chapter with its own
    -- rating only for readers it suits.
    and (chapters.translation_of_chapter_id is null
         or public.chapter_is_readable(chapters.translation_of_chapter_id))
    and (chapters.own_rating is null
         or public.own_rated_chapter_opens(chapters.own_rating, chapters.user_id));
$$;

/** browse_stories: the lists of Discover (S1-E5-02, SPEED-1). New in ADULT-18b: the same question
 *  as chapter_is_readable() for a chapter with its own rating. */
create or replace function public.browse_stories(list_kind text, list_key text DEFAULT NULL::text, category_slug text DEFAULT NULL::text, completion completion_status DEFAULT NULL::completion_status, language text DEFAULT NULL::text, sort_order text DEFAULT NULL::text, page_size integer DEFAULT 21, page_offset integer DEFAULT 0, popular_in text DEFAULT NULL::text, story_rating story_rating DEFAULT NULL::story_rating, story_length text DEFAULT NULL::text, genre_slug text DEFAULT NULL::text, languages_first text DEFAULT NULL::text, highest_rating story_rating DEFAULT NULL::story_rating, left_out_labels story_rating_reason[] DEFAULT NULL::story_rating_reason[], query_meaning text DEFAULT NULL::text, mood_slug text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $$
declare
  wanted_rows integer := least(greatest(coalesce(page_size, 21), 1), 60);
  ordering text := coalesce(sort_order, public.list_default_sort(list_kind));
  total integer;
  page jsonb;
  -- For "relevance": the term as a word query and as a pattern, worked out once.
  search_terms tsquery := case when list_kind = 'search' then public.search_query(list_key) end;
  search_pattern text := case when list_kind = 'search' then public.search_like_pattern(list_key) end;
  -- MARKETS-2d: the country whose ranking orders a popular list, or null for the overall one.
  ranked_country text;
  -- CLASSICS-ORDER: the languages whose stories come first, as a list (null: no such order).
  -- SEARCH-2d: the stories closest in meaning to the search, closest first (null: none asked,
  -- or the semantic_search switch is off).
  meaning_ids uuid[];
  first_languages text[] := case when coalesce(btrim(languages_first), '') <> ''
    then string_to_array(replace(languages_first, ' ', ''), ',') end;
begin
  -- Step 1: check what was asked for.
  if list_kind is null or not public.is_story_list_kind(list_kind) then
    raise exception 'Unknown list.' using errcode = 'invalid_parameter_value';
  end if;
  if list_kind in ('category', 'tag', 'writer', 'search') and coalesce(btrim(list_key), '') = '' then
    raise exception 'This list needs a key.' using errcode = 'invalid_parameter_value';
  end if;
  if ordering not in ('popular', 'updated', 'newest', 'oldest', 'title_az', 'title_za', 'writer', 'relevance', 'shared')
      or (ordering = 'relevance' and list_kind <> 'search')
      or (ordering = 'shared' and list_kind <> 'shared') then
    raise exception 'Unknown sort.' using errcode = 'invalid_parameter_value';
  end if;
  if coalesce(page_offset, 0) < 0 then
    raise exception 'The page can''t start before the first story.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 1a (user story 1.8, board A08): the Length filter knows two answers.
  if story_length is not null and story_length not in ('short', 'long') then
    raise exception 'Unknown length.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 1a (CLASSICS-ORDER): every code first in the list must look like a language code.
  if first_languages is not null and exists (
      select 1 from unnest(first_languages) as code where code !~ '^[a-z]{2,3}(-[A-Z]{2})?$') then
    raise exception 'Unknown language.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 1b (MARKETS-2d): "Popular in" a country. Only a country on the drop-down's list counts;
  -- one with too few ranked stories falls back to the overall ranking (popular_in is then null
  -- in the answer, so the page can say so).
  if popular_in is not null then
    if not public.is_popular_in_country(popular_in) then
      raise exception 'Unknown country.' using errcode = 'invalid_parameter_value';
    end if;
    if ordering = 'popular' and public.country_has_ranking(popular_in) then
      ranked_country := popular_in;
    end if;
  end if;
  -- Step 1c (SEARCH-2d): with the semantic_search switch on and a query vector from the
  -- /api/search Pages Function, the stories closest in meaning join the search's word matches.
  if list_kind = 'search' and query_meaning is not null
     and public.is_feature_enabled('semantic_search') then
    meaning_ids := public.stories_closest_in_meaning(query_meaning);
  end if;
  -- Step 2: the list once, numbered in the chosen order and counted in the same pass (QA-2a; it
  -- used to be read twice). Only one of the sort lines is switched on (the others are null for
  -- every row); the last two break ties: the newer story, then the address, so pages never
  -- overlap. A story the job hasn't scored yet counts as 0.
  -- User story 1.8 (board A08): the Rating and Length filters narrow the list before it is
  -- numbered, so the total, the pages and the order all agree.
  with list_rows as materialized (
    -- SPEED-1: only the columns the order and the filters need, straight from the story; the title
    -- as this reader may see it, because two orders and the search score read it. Worked out first
    -- ("materialized"), so the filters below look at this list's stories, never at every story.
    select rows_of_list.id, rows_of_list.user_id, rows_of_list.slug, rows_of_list.language_code,
      rows_of_list.edition_of_story_id, rows_of_list.first_published_at,
      rows_of_list.last_chapter_published_at, rows_of_list.rating, rows_of_list.rating_reasons,
      rows_of_list.genre_slugs, rows_of_list.mood_slugs,
      case when rows_of_list.title_hidden_at is null then rows_of_list.title
        else (select shown.title from public.story_as_shown(rows_of_list) as shown) end as title
    from public.listed_story_ids(list_kind, list_key, category_slug, completion, language,
                                 meaning_ids) as listed_ids
    join public.stories as rows_of_list on rows_of_list.id = listed_ids.story_id
  ),
  listed as (
    select listed_rows.* from list_rows as listed_rows
    -- SPEED-1: story_matches_list_filters() with the rating and the length as tests on the whole
    -- list. Under 10 readable chapters is short, 10 or more is long (board A08). The list has
    -- already checked the story, so only the chapter's own rules are left (readable_chapter_ids()).
    where (story_rating is null or listed_rows.rating = story_rating)
      and (story_length is null or (story_length = 'short') = (10 > (
        select count(*) from public.chapters
        where chapters.story_id = listed_rows.id
          and chapters.status = 'published' and chapters.deleted_at is null
          and not exists (
            select 1 from public.moderated_items
            where moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id
              and moderated_items.restored_at is null)
          and (chapters.translation_of_chapter_id is null
               or public.chapter_is_readable(chapters.translation_of_chapter_id))
          and (chapters.own_rating is null
               or public.own_rated_chapter_opens(chapters.own_rating, chapters.user_id)))))
      -- S1-E3-01 (Robert, 26 Nov 2026): one genre, through the GIN index on genre_slugs.
      and (genre_slug is null or listed_rows.genre_slugs @> array[genre_slug])
      -- MOODS-2 (Robert, 17 Dec 2026): one mood, through the GIN index on mood_slugs.
      and (mood_slug is null or listed_rows.mood_slugs @> array[mood_slug])
      -- User story 1.5 (board A05): a rating no higher than the one picked, and none of the labels
      -- the reader leaves out.
      and ((highest_rating is null and coalesce(cardinality(left_out_labels), 0) = 0)
           or public.story_passes_reader_choices(listed_rows.rating, listed_rows.rating_reasons,
                                                 highest_rating, left_out_labels))
  ),
  -- Step 2a: a search's word score, read from the kept search row instead of building it again
  -- for every story, and (SEARCH-2d) whether the words matched at all.
  scored as (
    select listed.*,
      case when ordering = 'relevance' then
        (case when public.search_fold(listed.title) like search_pattern then 2 else 0 end)
        + ts_rank(coalesce(documents.document, ''::tsvector), search_terms) end as word_score,
      case when ordering = 'relevance' and meaning_ids is not null then
        documents.document @@ search_terms or documents.search_text like search_pattern
        end as is_word_match
    from listed
    left join public.story_search_documents as documents
      on ordering = 'relevance' and documents.story_id = listed.id
  ),
  -- Step 2b (SEARCH-2d): each word match's place among the word matches, best first.
  placed as (
    select scored.*,
      case when scored.is_word_match then
        rank() over (partition by scored.is_word_match order by scored.word_score desc) end
        as word_place
    from scored
  ),
  numbered as (
    select listed.id, count(*) over () as list_total, row_number() over (order by
        -- CLASSICS-ORDER (Robert, 27 Nov 2026, 20:33 UTC): stories in the reader's languages
        -- first, then every other language, each part in the list's own order.
        case when first_languages is not null then listed.language_code = any(first_languages) end desc,
        -- Relevance, as story_search_rank(): 2 for the term inside the title, plus the word rank
        -- (word_score, worked out in "scored"). SEARCH-2d: with stories found by meaning, the two
        -- orders are fused by Reciprocal Rank Fusion: 1 / (60 + place among the word matches)
        -- plus 1 / (60 + place among the meaning matches), 60 being the usual constant.
        case when ordering = 'relevance' and meaning_ids is null then listed.word_score end desc,
        case when ordering = 'relevance' and meaning_ids is not null then
          coalesce(1.0 / (60 + listed.word_place), 0)
          + coalesce(1.0 / (60 + coalesce(array_position(meaning_ids, listed.id),
                                          array_position(meaning_ids, listed.edition_of_story_id))), 0)
          end desc,
        -- IDEAS-1e: "Most shared this week", by the last 7 days' chapter shares.
        case when ordering = 'shared' then public.story_shares_this_week(listed.id) end desc,
        -- MARKETS-2d: the country's own ranking first; a story with fewer than 5 readers there
        -- isn't ranked in it and follows, in the overall order.
        case when ranked_country is not null then coalesce(country_scores.score, -1) end desc,
        case when ordering in ('popular', 'relevance') then coalesce(scores.score, 0) end desc,
        case when ordering = 'updated' then listed.last_chapter_published_at end desc nulls last,
        case when ordering = 'newest' then listed.first_published_at end desc nulls last,
        case when ordering = 'oldest' then listed.first_published_at end asc nulls last,
        case when ordering = 'title_az' then listed.title collate "ro-x-icu" end asc,
        case when ordering = 'title_za' then listed.title collate "ro-x-icu" end desc,
        case when ordering = 'writer'
          then public.display_name(profiles.handle, profiles.pen_name) collate "ro-x-icu" end asc,
        listed.first_published_at desc nulls last,
        listed.slug) as position
    from placed as listed
    join public.profiles on profiles.id = listed.user_id
    left join public.story_scores as scores on scores.story_id = listed.id
    left join public.story_country_scores as country_scores
      on ranked_country is not null and country_scores.story_id = listed.id
      and country_scores.country_code = ranked_country
  ),
  -- Step 3: the page's cards. The total comes from any row; an empty list or a page past the end
  -- counts again below.
  page_rows as (
    select numbered.id, numbered.position, numbered.list_total from numbered
    order by numbered.position
    limit wanted_rows offset coalesce(page_offset, 0)
  )
  -- User story 1.8 (board A08): a search row also says how many reads the story has, the same
  -- public total its story page shows (story_read_total(), BOOKS-B2); other lists don't need it,
  -- so they don't pay for it.
  select coalesce(jsonb_agg(public.story_card_json(page_rows.id)
                            || public.story_list_row_extras(list_kind, page_rows.id)
                            order by page_rows.position), '[]'::jsonb),
         max(page_rows.list_total)
    into page, total
  from page_rows;
  -- Step 4: no rows means no total either. On the first page the list is empty; on a page past the
  -- end (rare) the first page is asked for the total (SPEED-1: it used to repeat every filter).
  if total is null and coalesce(page_offset, 0) = 0 then
    total := 0;
  elsif total is null then
    total := (public.browse_stories(list_kind, list_key, category_slug, completion, language,
      sort_order, 1, 0, popular_in, story_rating, story_length, genre_slug, languages_first,
      highest_rating, left_out_labels, query_meaning, mood_slug) ->> 'total')::integer;
  end if;
  return jsonb_build_object('total', total, 'stories', page, 'popular_in', ranked_country);
end;
$$;

/* ---------- 2. The statement of reasons for a step the site took by itself ---------- */

/** issue_statement_of_reasons: writes and sends a statement (S1-E10-04). New in ADULT-18b: `about` may
 *  carry automated_decision, for a step no person decided (DSA art. 17(3)(c)). */
create or replace function public.issue_statement_of_reasons(recipient_id uuid, chosen_action statement_action, ground statement_ground, ground_key text, facts text, about jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $$
declare
  new_statement public.statements_of_reasons;
  item_type public.reportable_type := (about ->> 'item_type')::public.reportable_type;
  item_id uuid := (about ->> 'item_id')::uuid;
begin
  -- Step 1: the stored copy, with a summary of the item made now.
  insert into public.statements_of_reasons (reference, user_id, case_id, sanction_id, story_id, action,
    item_type, item_summary, facts, ground, ground_key, automated_detection, automated_decision, restriction_ends_at,
    language, appeal_until)
  values (
    'S-' || lpad(nextval('public.statement_reference_seq')::text, 6, '0'),
    recipient_id, (about ->> 'case_id')::uuid, (about ->> 'sanction_id')::uuid, (about ->> 'story_id')::uuid,
    chosen_action, item_type,
    case when item_type is not null and item_id is not null then public.reportable_item_summary(item_type, item_id) end,
    nullif(btrim(coalesce(facts, '')), ''), ground, ground_key,
    coalesce((about ->> 'automated_detection')::boolean, false),
    coalesce((about ->> 'automated_decision')::boolean, false),
    (about ->> 'restriction_ends_at')::timestamptz,
    coalesce((select public.written_language_for(profiles.locale)
              from public.profiles where profiles.id = recipient_id), 'ro'),
    now() + interval '6 months')
  returning * into new_statement;
  -- Step 2: a statement without a case tells the person now; a case's notification links it.
  if new_statement.case_id is null then
    perform public.notify(recipient_id, 'moderation_decision', null,
      jsonb_build_object('statement_id', new_statement.id, 'story_id', new_statement.story_id));
  end if;
  return new_statement.id;
end;
$$;

/** notification_json: one notification as its reader sees it (S1-E7-01). New in ADULT-18b: a
 *  statement says whether the site decided it by itself, so the row doesn't name a moderator. */
create or replace function public.notification_json(target notifications)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $$
  select jsonb_build_object(
    'id', target.id,
    'kind', target.kind,
    'category', public.notification_category(target.kind),
    'actors', coalesce((
      select jsonb_agg(jsonb_build_object('handle', profiles.handle,
          'display_name', public.display_name(profiles.handle, profiles.pen_name)) order by actor.position)
      from (select listed.id, listed.position
            from unnest(target.actor_user_ids) with ordinality as listed(id, position)
            where not public.is_blocked_with(listed.id)
            order by listed.position limit 2) as actor
      join public.profiles on profiles.id = actor.id), '[]'::jsonb),
    'actor_count', target.actor_count - (select count(*)::integer from unnest(target.actor_user_ids) as listed(id)
      where public.is_blocked_with(listed.id)),
    -- ADMIN-2b3: the title as the recipient may see it (S1-E11-08).
    'story', (select jsonb_build_object('slug', stories.slug, 'title', (public.story_as_shown(stories)).title)
              from public.stories where stories.id = target.story_id),
    -- CHAPTER-KINDS: the chapter's kind and number among chapters, for "the prologue of …".
    'chapter', (select jsonb_build_object('code', chapters.code, 'title', chapters.published_title,
                  'position', chapters.position)
                  || coalesce(public.chapter_kind_place_json(chapters.id), '{}'::jsonb)
                from public.chapters where chapters.id = target.chapter_id),
    'comment_excerpt', (select left(comments.body, 140) from public.comments
                        where comments.id = target.comment_id and target.kind <> 'comment_reactions'
                          and comments.deleted_at is null
                          and not public.is_moderated_away('comment', comments.id)),
    -- IDEAS-1e: the paragraph a comment is on today (a number), "earlier" when the writer has
    -- since changed it, or null for a comment on the whole chapter; the link opens its thread.
    'comment_place', (select public.comment_paragraph_json(comments, chapters.published_body)
                      from public.comments join public.chapters on chapters.id = comments.chapter_id
                      where comments.id = target.comment_id
                        and target.kind in ('comment_on_chapter', 'comment_reply', 'comment_reactions')
                        and comments.deleted_at is null
                        and not public.is_moderated_away('comment', comments.id)),
    -- E11: the comment itself, while it is still up, so the link opens the chapter at that
    -- comment (or reply) instead of at the top of the comments. Its ID is the comment's, never a
    -- person's (CLAUDE.md rule 15).
    'comment_id', (select comments.id from public.comments
                   where comments.id = target.comment_id
                     and target.kind in ('comment_on_chapter', 'comment_reply', 'comment_reactions')
                     and comments.deleted_at is null
                     and not public.is_moderated_away('comment', comments.id)),
    'decision', case when target.kind = 'moderation_decision' then target.decision end,
    'outcome', case when target.kind = 'report_outcome' then public.report_outcome_of(target.decision) end,
    'statement', (select jsonb_build_object('reference', statements_of_reasons.reference,
                    'action', statements_of_reasons.action,
                    'is_automatic', statements_of_reasons.automated_decision)
                  from public.statements_of_reasons where statements_of_reasons.id = target.statement_id),
    'item', case when target.case_id is not null and target.kind = 'moderation_decision'
                 then public.notification_item_json(target.case_id) end,
    'report_reference', case when target.kind = 'report_outcome'
                 then (select reports.reference from public.reports
                       where reports.case_id = target.case_id and reports.user_id = target.user_id
                       order by reports.created_at limit 1) end,
    'appeal', (select jsonb_build_object('reference', appeals.reference, 'outcome', appeals.status,
                 'statement_reference', statements_of_reasons.reference)
               from public.appeals join public.statements_of_reasons on statements_of_reasons.id = appeals.statement_id
               where appeals.id = target.appeal_id),
    'mail', (select jsonb_build_object('reference', moderator_mail_threads.reference,
               'subject', moderator_mail_threads.subject)
             from public.moderator_mail_threads where moderator_mail_threads.id = target.mail_thread_id),
    -- FORUMS-2c: the space a join request or approval is about, while the reader may see it.
    'space', (select jsonb_build_object('slug', spaces.slug, 'name', spaces.name)
              from public.spaces where spaces.id = target.space_id and spaces.deleted_at is null
                and public.space_card_visible(spaces)),
    -- FORUMS-2d: what a moderator asked the person to change, why, and by when.
    'change_request', (select jsonb_build_object('item', requests.item, 'reason', requests.reason,
                         'due_at', requests.due_at, 'is_open', requests.resolved_at is null,
                         'space', (select jsonb_build_object('slug', spaces.slug, 'name', spaces.name)
                                   from public.spaces where spaces.id = requests.space_id))
                       from public.customisation_change_requests as requests
                       where requests.id = target.change_request_id),
    -- ADMIN-2b1: what staff changed about the writer's story, and why (S1-E11-08 criterion 4).
    'staff_change', case when target.kind = 'story_changed_by_staff'
                      then public.notification_staff_change_json(target.story_revision_id) end,
    -- ADMIN-2c1: the data request a notice is about: its reference, deadline and why it moved.
    'data_request', (select jsonb_build_object('reference', data_requests.reference,
                       'deadline', public.data_request_deadline(data_requests),
                       'extension_reason', data_requests.extension_reason)
                     from public.data_requests where data_requests.id = target.data_request_id),
    -- CONTESTS-13a2b: the landing page whose entries opened, with its title in each language,
    -- while the page is still up (an archived page gives null, and the row has no link).
    'landing_page', (select jsonb_build_object('slug', pages.slug,
                       'title_ro', live.content #>> '{blocks,0,ro,title}',
                       'title_en', live.content #>> '{blocks,0,en,title}')
                     from public.landing_pages as pages
                     cross join lateral public.landing_page_live_version(pages.id) as live
                     where pages.id = target.landing_page_id and pages.archived_at is null
                       and live.id is not null),
    -- GAPS-12h: the live session about to start, with its title in each language, while it is
    -- still listed (a deleted session gives null, and the row has no link).
    'live_session', (select jsonb_build_object('title_ro', live_sessions.title_ro,
                       'title_en', live_sessions.title_en, 'starts_at', live_sessions.starts_at)
                     from public.live_sessions
                     where live_sessions.id = target.live_session_id and live_sessions.deleted_at is null),
    -- GAPS-16a: the followed thread with new replies, while the reader may still open it.
    'forum_thread', (select jsonb_build_object('number', forum_threads.thread_number,
                       'forum_slug', (select forums.slug from public.forums
                                      where forums.id = forum_threads.forum_id),
                       'title', forum_threads.title)
                     from public.forum_threads
                     where forum_threads.id = target.forum_thread_id
                       and public.forum_thread_is_shown(forum_threads)),
    -- IDEAS-3a: the rank a writer just reached, and their own handle for the link to their profile.
    'writer_rank', case when target.kind = 'rank_reached' then target.writer_rank end,
    'own_handle', case when target.kind = 'rank_reached'
                    then (select profiles.handle from public.profiles where profiles.id = target.user_id) end,
    -- ADMIN-EDIT: the account detail staff changed, and why.
    'profile_change', case when target.kind = 'profile_changed_by_staff'
                        then public.notification_profile_change_json(target.profile_change_id) end,
    'is_required', target.is_required,
    'is_read', target.read_at is not null,
    'at', target.updated_at);
$$;

/* ---------- 3. Closing what is out ---------- */

/**
 * adult_work_closed_words: LEGAL's words to the writer (22 Dec 2026, 23:42 UTC), with the name the
 *   site gives the rating (18+) beside the one in the Terms (Adult).
 * Input: language, 'ro' or 'en'; is_chapter, true for one chapter. Returns: the text.
 * Internal: close_adult_work_of(). The first sentence is also in writing.json (labels.adultClosed).
 */
create function public.adult_work_closed_words(language text, is_chapter boolean)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when language = 'ro' and is_chapter then
      'Doar tu mai vezi capitolul acesta. E clasificat 18+ (Adulți), iar astfel de capitole pot publica doar membrii de la 18 ani în sus (Termeni, Clasificări). Site-ul a făcut asta automat, după data nașterii sau verificarea vârstei din cont. Nu s-a șters nimic. Ca să-l distribui din nou, schimbă ce îl face pentru Adulți, apoi clasificarea. Dacă e o greșeală, poți contesta timp de șase luni.'
    when language = 'ro' then
      'Doar tu mai vezi povestea aceasta. E clasificată 18+ (Adulți), iar astfel de povești pot publica doar membrii de la 18 ani în sus (Termeni, Clasificări). Site-ul a făcut asta automat, după data nașterii sau verificarea vârstei din cont. Nu s-a șters nimic. Ca s-o distribui din nou, schimbă ce o face pentru Adulți, apoi clasificarea. Dacă e o greșeală, poți contesta timp de șase luni.'
    when is_chapter then
      'Only you can see this chapter now. It is rated 18+ (Adult), and only members of 18 and over can publish Adult chapters (Terms, Ratings). The site did this automatically, from the date of birth or the age check on the account. Nothing was deleted. To share the chapter again, change what makes it Adult and then its rating. If this is wrong, you can appeal for six months.'
    else
      'Only you can see this story now. It is rated 18+ (Adult), and only members of 18 and over can publish Adult stories (Terms, Ratings). The site did this automatically, from the date of birth or the age check on the account. Nothing was deleted. To share the story again, change what makes it Adult and then its rating. If this is wrong, you can appeal for six months.'
  end;
$$;

comment on function public.adult_work_closed_words(text, boolean) is
  'Internal: the words of the statement of reasons for Adult work closed under 18 (ADULT-18b).';
revoke execute on function public.adult_work_closed_words(text, boolean) from public, anon, authenticated;

/**
 * record_adult_work_closed: the audit row and the statement of reasons for one story or chapter.
 * Input: writer_id; story_id; chapter_id, null for the whole story; before_state, what the audit
 *   log keeps for the undo.
 * Internal: close_adult_work_of().
 */
create function public.record_adult_work_closed(writer_id uuid, story_id uuid, chapter_id uuid, before_state jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  is_chapter boolean := chapter_id is not null;
  writer_language text;
begin
  -- Step 1: the record, in the site's own name: no person took this step.
  insert into public.audit_log (actor, action, target_type, target_id, target_user_id, reason, before_values, after_values)
  values ('system',
    case when is_chapter then 'chapter.adult_closed_under_18' else 'story.adult_closed_under_18' end,
    case when is_chapter then 'chapters' else 'stories' end,
    coalesce(chapter_id, story_id)::text, writer_id,
    'ADULT-18b: only members of 18 and over publish Adult work (Robert, 22 Dec 2026).',
    before_state, case when is_chapter then jsonb_build_object('opens_for', 'writer')
                       else jsonb_build_object('visibility', 'private') end);
  -- Step 2: the statement, in the language the writer's other statements use, with its notification.
  select coalesce(public.written_language_for(profiles.locale), 'ro') into writer_language
  from public.profiles where profiles.id = writer_id;
  perform public.issue_statement_of_reasons(writer_id, 'hide', 'terms', 'rating_rules',
    public.adult_work_closed_words(writer_language, is_chapter),
    jsonb_build_object('story_id', story_id,
      'item_type', case when is_chapter then 'chapter' else 'story' end,
      'item_id', coalesce(chapter_id, story_id),
      'automated_detection', true, 'automated_decision', true));
end;
$$;

comment on function public.record_adult_work_closed(uuid, uuid, uuid, jsonb) is
  'Internal: the audit row and the statement of reasons for one Adult story or chapter closed under 18 (ADULT-18b).';
revoke execute on function public.record_adult_work_closed(uuid, uuid, uuid, jsonb) from public, anon, authenticated;

/**
 * close_adult_work_of: closes the 18+ stories and chapters of a writer known to be under 18 to
 *   everyone but the writer. Safe to run again: work that is already closed is left alone.
 * Input: writer_id. Returns: how many stories and chapters it closed (0 when the writer isn't
 *   known to be under 18).
 * Internal: this migration and the trigger profiles_close_adult_work.
 */
create function public.close_adult_work_of(writer_id uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  open_story record;
  open_chapter record;
  closed_count integer := 0;
begin
  if not public.writer_is_known_under_18(writer_id) then
    return 0;
  end if;
  -- Step 1: each whole story rated 18+. Its other languages follow it (stories_editions_follow_first).
  for open_story in
    select stories.id, stories.visibility from public.stories
    where stories.user_id = writer_id and stories.rating = '18_plus' and stories.visibility <> 'private'
      and stories.edition_of_story_id is null and stories.classic_author_id is null
      and stories.deleted_at is null
    order by stories.created_at
  loop
    update public.stories set visibility = 'private' where stories.id = open_story.id;
    perform public.record_adult_work_closed(writer_id, open_story.id, null,
      jsonb_build_object('visibility', open_story.visibility));
    closed_count := closed_count + 1;
  end loop;
  -- Step 2: each chapter that is out and 18+ by itself, in a story others still read. Nothing on
  -- the chapter changes: chapter_is_readable() keeps it closed. Told once.
  for open_chapter in
    select chapters.id, chapters.story_id from public.chapters
    join public.stories on stories.id = chapters.story_id
    where stories.user_id = writer_id and stories.visibility <> 'private'
      and stories.classic_author_id is null and stories.deleted_at is null
      and chapters.own_rating = '18_plus' and chapters.status = 'published' and chapters.deleted_at is null
      and not exists (select 1 from public.audit_log
                      where audit_log.action = 'chapter.adult_closed_under_18'
                        and audit_log.target_id = chapters.id::text)
    order by chapters.created_at
  loop
    perform public.record_adult_work_closed(writer_id, open_chapter.story_id, open_chapter.id,
      jsonb_build_object('opens_for', 'readers'));
    closed_count := closed_count + 1;
  end loop;
  return closed_count;
end;
$$;

comment on function public.close_adult_work_of(uuid) is
  'Internal: closes the 18+ stories and chapters of a writer known to be under 18 to everyone else, and tells the writer why (ADULT-18b).';
revoke execute on function public.close_adult_work_of(uuid) from public, anon, authenticated;

/**
 * profiles_close_adult_work: the same step when a member's age changes: the Finish account page
 *   (set_my_birth_date()), a correction by staff (admin_set_birth_date()) and every age check.
 * Trigger: after update of the birth and age check columns on profiles, only when one changed.
 */
create function public.profiles_close_adult_work()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.close_adult_work_of(new.id);
  return null;
end;
$$;

comment on function public.profiles_close_adult_work() is
  'Trigger: closes 18+ work when a member''s age turns out to be under 18 (ADULT-18b).';
revoke execute on function public.profiles_close_adult_work() from public, anon, authenticated;

create trigger profiles_close_adult_work
  after update of birth_date, birth_year, birth_month, age_check_result on public.profiles
  for each row
  when ((old.birth_date, old.birth_year, old.birth_month, old.age_check_result)
        is distinct from (new.birth_date, new.birth_year, new.birth_month, new.age_check_result))
  execute function public.profiles_close_adult_work();

/* ---------- 4. An 18+ first chapter outside the reader ---------- */

/** link_card_story_details: what a story's link card shows (LINKCARDS). New in ADULT-18b: no opening
 *  line from a first chapter that is 18+ by itself (BUILD ORDER, 23 Dec 2026). */
create or replace function public.link_card_story_details(story_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $$
declare
  story public.stories;
  card_language text;
begin
  -- Step 1: a live story with a public preview, as get_link_preview() decides.
  select * into story from public.stories
  where stories.id = story_id and stories.deleted_at is null and stories.first_published_at is not null;
  if not found or story.visibility = 'private' or story.class_only
     or public.is_moderated_away('story', story.id) then
    return null;
  end if;
  story := public.story_as_shown(story);
  card_language := public.link_card_language(story.language_code);
  -- Step 2: the details. Every story's cover is drawn in its colour, except an Adult story with
  -- sexual content or nudity, or an Erotica (18+) genre: that one gets the plain cover ('plain';
  -- Robert, 11 Dec 2026, replacing P07's plain cover for every Young Adult and Adult story). An
  -- automatic or uploaded cover sends the automatic design's colour, the one the site draws for
  -- it (automatic_cover_background()).
  return jsonb_build_object(
    'kind', case when story.classic_author_id is null then 'story' else 'classic' end,
    'language', card_language,
    'title', story.title,
    -- LINKCARDS-FIT (canvas Version 94): a classic names its author; anyone else is named by
    -- pen name, else "@username", as every card writes a member's name.
    'writer', (select coalesce(
                 (select classic_authors.name from public.classic_authors
                  where classic_authors.id = story.classic_author_id),
                 public.link_card_writer_name(profiles.handle, profiles.pen_name))
               from public.profiles where profiles.id = story.user_id),
    'blurb', nullif(btrim(story.blurb), ''),
    'rating', story.rating,
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'genre', public.story_genre_name(story.id, card_language),
    'completion', story.completion_status,
    'chapter_count', (select count(*) from public.chapters
                      where chapters.story_id = story.id and chapters.status = 'published'
                        and chapters.deleted_at is null),
    'year', case when story.classic_author_id is not null then story.first_published_year end,
    -- HISTDOC-1 (board B25): the card says "Historical text" and "Adult", never its genre.
    'historical_document', story.context_note is not null,
    -- Canvas Version 49 (Robert, 11 Dec 2026): a classic's card quotes its opening line, so the
    -- start of its first published chapter goes along; the drawing finds the first sentence.
    -- HISTDOC-1 (board B25): a historical document's card quotes nothing; nor does an Adult classic's,
    -- nor one whose first chapter is 18+ by itself (ADULT-18b).
    'opening', case when story.classic_author_id is not null and story.context_note is null
                         and story.rating <> '18_plus' then
      (select case when public.chapter_rating_shown(story, chapters) <> '18_plus'
                   then left(chapters.published_body, 1200) end
       from public.chapters
       where chapters.story_id = story.id and chapters.status = 'published' and chapters.deleted_at is null
         and not public.is_moderated_away('chapter', chapters.id)
       order by chapters.position limit 1) end,
    'cover', jsonb_build_object(
      'kind', story.cover_kind,
      'background', case when story.cover_kind = 'drawn' then story.cover_background
                         else public.automatic_cover_background(story.id) end,
      'style', story.cover_style,
      -- ANTHEM-FLAGS-1 (DESIGN, 16 Dec 2026, 20:37 UTC, board P02 follows the cover): an official
      -- national anthem's card draws its cover in the flag's colour, as the site does; the card's
      -- details change, so its stored picture is redrawn on its own.
      'anthem_flag', (select works.flag_country from public.classic_works as works
                      where works.story_id = story.id and works.anthem_kind = 'national_official'),
      -- HISTDOC-1 (board B25): a historical document always draws the plain cover.
      'plain', story.context_note is not null or story.rating = '18_plus' and (
        story.rating_reasons && array['sexual_content', 'nudity']::public.story_rating_reason[]
        or exists (select 1 from public.genres
                   where genres.slug = any(story.genre_slugs) and genres.minimum_rating = '18_plus'))));
end;
$$;

/** landing_passage: a passage of a classic for the front page (S1-E5-08). New in ADULT-18b: never from
 *  a first chapter rated above All ages by itself, as the story must be All ages too. */
create or replace function public.landing_passage(wanted_language text DEFAULT 'en'::text, skip_slug text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $$
  with candidates as (
    -- Step 1: up to 30 classics in random order, the wanted language first, then English. The CTE
    -- is read twice below, so Postgres works it out once and both reads see the same 30.
    select stories.id, stories.slug, stories.title, authors.name as author,
      (stories.language_code = wanted_language) as is_wanted
    from public.stories
    join public.classic_authors as authors on authors.id = stories.classic_author_id
    where stories.deleted_at is null and stories.visibility = 'public'
      and stories.first_published_at is not null and stories.rating = 'all_ages'
      and stories.title_hidden_at is null and not stories.class_only and not stories.is_app_only
      and cardinality(stories.hidden_in_countries) = 0
      and stories.language_code in (wanted_language, 'en')
      and not public.is_moderated_away('story', stories.id)
    order by (stories.language_code = wanted_language) desc, random()
    limit 30
  ),
  answer as (
    -- Step 2: the first classic other than the one shown now (skip_slug) whose first published
    -- chapter has a paragraph that reads alone; one of that chapter's first ten such paragraphs, at
    -- random. The one shown now may still be a wrong choice, so a small pool keeps three titles.
    select candidates.id, candidates.slug, candidates.title, candidates.author, candidates.is_wanted,
      first_chapter.code, coalesce(first_chapter.published_title, '') as chapter_title,
      picked.passage
    from candidates
    cross join lateral (
      select chapters.id, chapters.code, chapters.published_title, chapters.published_body,
        chapters.own_rating
      from public.chapters
      where chapters.story_id = candidates.id and chapters.status = 'published'
        and chapters.deleted_at is null
        and not public.is_moderated_away('chapter', chapters.id)
      order by chapters.position
      limit 1
    ) as first_chapter
    cross join lateral (
      select paragraphs.passage
      from (select * from public.landing_paragraphs(first_chapter.published_body) limit 10) as paragraphs
      order by random()
      limit 1
    ) as picked
    where candidates.slug is distinct from skip_slug
      and coalesce(first_chapter.own_rating, 'all_ages') = 'all_ages'
    order by candidates.is_wanted desc
    limit 1
  ),
  other_titles as (
    -- Step 3: two other classics from the same 30 for the wrong choices, the passage's language
    -- first, each with a title of its own (a classic loaded in two languages can share a title).
    select distinct on (candidates.title) candidates.title, candidates.author, candidates.is_wanted
    from candidates
    cross join answer
    where candidates.id <> answer.id and candidates.title <> answer.title
    order by candidates.title, random()
  ),
  wrong_choices as (
    select other_titles.title, other_titles.author
    from other_titles
    cross join answer
    order by (other_titles.is_wanted = answer.is_wanted) desc, random()
    limit 2
  )
  -- Step 4: the passage and its source as before, plus the three choices in random order.
  select jsonb_build_object(
      'passage', answer.passage,
      'story_slug', answer.slug,
      'story_title', answer.title,
      'author', answer.author,
      'chapter_code', answer.code,
      'chapter_title', answer.chapter_title,
      'choices', (
        select coalesce(jsonb_agg(jsonb_build_object('title', choice.title, 'author', choice.author)
          order by random()), '[]'::jsonb)
        from (
          select answer.title, answer.author
          union all
          select wrong_choices.title, wrong_choices.author from wrong_choices
        ) as choice))
  from answer;
$$;

/* ---------- 5. The work that is out today ---------- */

-- Each writer with 18+ work that others can open; close_adult_work_of() checks the age itself.
select public.close_adult_work_of(writers.user_id)
from (
  select stories.user_id from public.stories
  where stories.classic_author_id is null and stories.deleted_at is null
    and stories.visibility <> 'private'
    and (stories.rating = '18_plus'
         or exists (select 1 from public.chapters
                    where chapters.story_id = stories.id and chapters.own_rating = '18_plus'
                      and chapters.status = 'published' and chapters.deleted_at is null))
  group by stories.user_id
) as writers;
