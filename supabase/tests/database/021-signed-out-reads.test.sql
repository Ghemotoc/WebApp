-- Database test: what a signed-out visitor can read (story S1-E1-02 acceptance criterion
-- "Given a signed-out client, when it queries any table directly, then it receives only rows a
-- public-read policy allows").
-- Walks every table in public as the anon role and compares what comes back with the rows the
-- public-read policies allow. A new table that leaks rows to signed-out visitors fails here.
-- A table anon holds no select grant on counts as 0 rows: the Data API refuses it outright
-- (S1-E1-02 fix, 17 Oct 2026; 003-table-grants-match-policies checks the grants themselves).
begin;

create extension if not exists pgtap with schema extensions;

select plan(1);

-- Count, for every public table, the rows a signed-out visitor can see.
create function pg_temp.rows_visible_to_anon()
returns table (table_name text, visible_rows bigint)
language plpgsql
as $$
declare
  public_table record;
begin
  for public_table in
    select tables.relname::text as name
    from pg_class as tables
    join pg_namespace as schemas on schemas.oid = tables.relnamespace
    where schemas.nspname = 'public' and tables.relkind in ('r', 'p')
    order by 1
  loop
    table_name := public_table.name;
    -- Without a select grant, on the table or on named columns (S1-E10-32), the API refuses the whole
    -- table: nothing is visible.
    if not has_any_column_privilege('anon', format('public.%I', public_table.name), 'SELECT') then
      visible_rows := 0;
      return next;
      continue;
    end if;
    -- Run the count as the anon role, exactly as an API request would.
    set local role anon;
    execute format('select count(*) from public.%I', public_table.name) into visible_rows;
    reset role;
    return next;
  end loop;
end;
$$;

-- Expected: only the public flags and settings, and the published legal documents (S1-E14-01);
-- nothing from any other table. Each story that adds a table adds its line here.
select results_eq(
  $$ select table_name, visible_rows from pg_temp.rows_visible_to_anon() order by table_name $$,
  $$ select * from (values
       -- The stored totals of About us: visitors get them only through about_page_numbers() (S1-E5-15).
       ('about_page_numbers_kept', 0::bigint),
       -- The addresses kept with that evidence: nobody, only through logged functions (S1-E10-23).
       ('abuse_image_addresses', 0::bigint),
       -- Evidence about suspected child abuse images: safeguarding staff only (ADMIN-2e2b).
       ('abuse_image_evidence', 0::bigint),
       -- The uploader's notice, waiting for the police report: safeguarding staff only (S1-E10-18).
       ('abuse_image_notices', 0::bigint),
       -- Reversed decisions about such images: safeguarding staff only (S1-E10-29).
       ('abuse_image_reversals', 0::bigint),
       -- Delete my account: each person's own requests (S1-E13-03).
       ('account_deletions', 0::bigint),
       -- The last day each account was used: each person's own row (INACTIVE-1).
       ('account_last_used', 0::bigint),
       -- Staff notes on an account: staff with the Users area only (LOGS-1a).
       ('account_staff_notes', 0::bigint),
       -- Slot bookings and our own house ads: owner and admin only (SPONSORS-e1).
       ('ad_bookings', 0::bigint),
       -- The ad slot catalogue: which slots exist, no personal data (SPONSORS-a1, S1-E12-01).
       ('ad_blocked_categories', (select count(*) from public.ad_blocked_categories)),
       -- 29: CALM-5 added the reader's side box (chapter_side), BOOKS-A01 the home and hub slots,
       -- BOOKS-A03 the hub's wide banner under 1200 px (hub_wide), bundle 3 the profile's side
       -- box (board C04, profile_side) and the Library's lower banner (board C01,
       -- library_lower_wide), board D01 the two Write slots (write_wide, write_lower), bundle 7
       -- five forum and space slots (boards F02 to F08: forum_search_wide, forum_side,
       -- forum_wide, spaces_wide, space_side).
       ('ad_slots', 30::bigint),
       ('age_check_attempts', 0::bigint),
       ('age_check_sessions', 0::bigint),
       -- Proof of age files and parent or guardian links: the member's own only (DIDIT-1b).
       ('age_proof_files', 0::bigint),
       ('age_proof_guardian_links', 0::bigint),
       ('appeals', 0::bigint),
       -- A student's own "due tomorrow" reminders (MUST-1d).
       ('assignment_reminders', 0::bigint),
       ('audit_log', 0::bigint),
       -- The link to a banned person's data copy, staff only (S1-E13-10).
       ('banned_account_copy_links', 0::bigint),
       ('banned_email_hashes', 0::bigint),
       ('blocks', 0::bigint),
       -- The brand slots: owner and admin only; visitors read brand_assets_published() (BRAND-1a).
       ('brand_assets', 0::bigint),
       -- The call log: owner and admin only (LOGS-1).
       ('call_log', 0::bigint),
       -- Sponsor campaign totals: owner and admin only (SPONSORS-c).
       ('campaign_daily_stats', 0::bigint),
       ('case_actions', 0::bigint),
       -- Possible returning user links: moderation staff only (ADMIN-2f2).
       ('case_account_links', 0::bigint),
       -- The text kept with a case: nobody, only through the case functions (S1-E10-40).
       ('case_kept_texts', 0::bigint),
       ('case_messages', 0::bigint),
       ('cases', 0::bigint),
       ('categories', (select count(*) from public.categories)),
       -- Music and video cards reach readers only through get_chapter() (S1-E3-10).
       ('canva_connections', 0::bigint),
       -- Certificates: the student's own, read through functions (S1-E8-12).
       ('certificates', 0::bigint),
      ('chapter_embeds', 0::bigint),
       ('chapter_finishes', 0::bigint),
       ('chapter_likes', 0::bigint),
       -- The record of a writer's chapter moves is theirs alone (GAPS-11).
       ('chapter_moves', 0::bigint),
       ('chapter_plan_characters', 0::bigint),
       ('chapter_plans', 0::bigint),
       ('chapter_reads', 0::bigint),
       -- Reads by country and the per-country scores: staff only (MARKETS-2d).
       ('chapter_reads_by_country', 0::bigint),
       -- Reads by hour and by where they started: staff only; writers through story_stats() (PREMIUM-4).
       ('chapter_reads_by_hour', 0::bigint),
       ('chapter_reads_by_source', 0::bigint),
       ('chapter_revisions', 0::bigint),
       ('chapter_scenes', 0::bigint),
       ('chapter_shares', 0::bigint),
       ('chapters', 0::bigint),
       -- Names for characters (S1-E3-28): everybody may read them, and a new database has none.
       ('character_name_languages', 0::bigint),
       ('character_name_meanings', 0::bigint),
       ('character_name_pages', 0::bigint),
       ('character_names', 0::bigint),
       -- Which classmates' chapters a pupil opened, so points follow reading: own rows only (S1-E8-13).
       ('class_chapter_opens', 0::bigint),
       -- Flags about class points for our moderators: moderation staff only (S1-E8-16).
       ('class_competition_criteria', 0::bigint),
       ('class_competition_entrants', 0::bigint),
       ('class_competition_results', 0::bigint),
       ('class_competition_scores', 0::bigint),
       ('class_competitions', 0::bigint),
       ('class_criteria_templates', 0::bigint),
       ('class_point_flags', 0::bigint),
       -- Points a pupil gave to classmates' chapters: the giver's own rows and our moderators (S1-E8-13).
       ('class_point_gifts', 0::bigint),
       -- A teacher's points and private notes on pupils' work: the teacher's own rows and our moderators (S1-E8-14).
       ('class_teacher_points', 0::bigint),
       -- An author page's earlier addresses, public so an old link can redirect (AUTHOR-1a).
       ('classic_author_old_slugs', (select count(*) from public.classic_author_old_slugs)),
       -- Which classic writers have a page: read only by the byline and the sitemap (S1-E5-17).
       ('classic_author_totals', 0::bigint),
       -- The real authors of public-domain classics, public on every byline (S1-E5-06).
       ('classic_authors', (select count(*) from public.classic_authors)),
       -- Classics' public-domain details are staff-only (S1-E11-16); readers get the source
       -- through the story page.
       -- Which classics passed the check and which sources allow a download: staff with Classics only (S1-E5-31).
       ('classic_download_checks', 0::bigint),
       ('classic_download_sources', 0::bigint),
       ('classic_works', 0::bigint),
       ('client_errors', 0::bigint),
       ('cms_versions', 0::bigint),
       ('comment_downvotes', 0::bigint),
       ('comment_reactions', 0::bigint),
       ('comment_nudge_words', 0::bigint),
       ('comments', 0::bigint),
       -- The compliance log is for the owner and admins (S1-E11-04).
       ('compliance_log_entries', 0::bigint),
       ('confusable_characters', 0::bigint),
       ('consents', 0::bigint),
       -- The age rules by country are public: the sign-up form reads them (MARKETS-1).
       ('country_age_rules', (select count(*) from public.country_age_rules)),
       ('customisation_change_requests', 0::bigint),
       -- Contests and entries: staff, and a writer's own entries (CONTESTS-13b1).
       ('contest_entries', 0::bigint),
       ('contests', 0::bigint),
       -- Private messages are the two people's only (S1-E9-01).
       ('conversation_members', 0::bigint),
       ('conversations', 0::bigint),
       ('copied_work_notes', 0::bigint),
       ('daily_activity_totals', 0::bigint),
       ('daily_metrics', 0::bigint),
       ('data_requests', 0::bigint),
       -- Throwaway email domains: staff who may view the settings only (ADMIN-2f1).
       ('disposable_email_domains', 0::bigint),
       -- Notification emails: each person's own (S1-E7-02).
       ('email_outbox', 0::bigint),
       ('email_unsubscribe_keys', 0::bigint),
       -- Download my data: each person's own (S1-E13-02).
       ('exports', 0::bigint),
       ('feature_flags', (select count(*) from public.feature_flags where is_public)),
       -- Featured this week: staff with the Featured area only; visitors read featured_stories_now() (LOOK-4a).
       ('featured_picks', 0::bigint),
       ('finished_thanks', 0::bigint),
       ('follows_stories', 0::bigint),
       -- First readers: every look goes through a function (S1-E3-24).
       ('first_reader_answers', 0::bigint),
       ('first_reader_copies', 0::bigint),
       ('first_readers', 0::bigint),
       -- Who follows a series: the follower only (PREMIUM-2d).
       ('follows_series', 0::bigint),
       ('follows_users', 0::bigint),
       -- Forum categories, forums and subforums with their names: public (FORUMS-1a), but never
       -- a space's hidden forum (FORUMS-2a).
       ('forum_names', (select count(*) from public.forum_names join public.forums on forums.id = forum_names.forum_id
                        where forums.space_id is null and forums.deleted_at is null)),
       -- Forum threads, posts and earlier versions: read only through functions (FORUMS-1b).
       ('forum_post_revisions', 0::bigint),
       ('forum_posts', 0::bigint),
       -- Read marks and thread reads: only one's own (FORUMS-1d).
       ('forum_read_marks', 0::bigint),
       -- A member's own votes and followed threads (GAPS-16a, GAPS-16c).
       ('forum_post_votes', 0::bigint),
       ('forum_thread_follows', 0::bigint),
       ('forum_thread_reads', 0::bigint),
       -- View totals: through the thread page only (GAPS-16d).
       ('forum_thread_views', 0::bigint),
       ('forum_threads', 0::bigint),
       ('forums', (select count(*) from public.forums where deleted_at is null and space_id is null)),
       -- Bookshop genres with their names, for the genre picker and the filters (S1-E3-01); the 18+
       -- genres stay hidden from a visitor, as from anyone too young for 18+ (rule 18).
       ('genres', (select count(*) from public.genres
                   where minimum_rating = 'all_ages' or public.rating_allows(minimum_rating))),
       -- Paragraphs for Guess the title: the writer's own only; the game answers through a function (S1-E11-114).
       ('guess_game_picks', 0::bigint),
       -- Guide reviews: staff with the Guides area only; visitors read published_guides() (GUIDES-1).
       ('guide_reviews', 0::bigint),
       -- Historical document acceptances: the member's own only (HISTDOC-1).
       ('help_groups', 0::bigint),
       ('help_page_places', 0::bigint),
       ('historical_document_acceptances', 0::bigint),
       -- Home page comment picks: the reader's own and featured staff's; visitors get the card through a function (GAPS-13).
       ('home_comment_picks', 0::bigint),
       -- Our own house ads: owner and admin only (SPONSORS-e1).
       ('house_ads', 0::bigint),
       ('identity_link_requests', 0::bigint),
       ('interface_text_overrides', 0::bigint),
       ('invites', 0::bigint),
       ('jobs', 0::bigint),
       ('join_prompt_promotions', 0::bigint),
       -- Which tags were joined, and on which stories they were: staff only (S1-E18-39).
       ('joined_tag_stories', 0::bigint),
       ('joined_tags', 0::bigint),
       -- A sketch kept from the home page is its writer's only (KEEPIT-1).
       ('kept_sketches', 0::bigint),
       -- Landing pages: staff only; visitors read the live page through landing_page() (S1-E11-14).
       -- A reader's own Remind me requests (CONTESTS-13a2b).
       ('landing_page_reminders', 0::bigint),
       ('landing_page_versions', 0::bigint),
       ('landing_pages', 0::bigint),
       ('languages', (select count(*) from public.languages)),
       -- A reader's library and places are theirs only (S1-E4-03).
       -- The learning path: a writer's own ticks; the seven days are for signed-in members (GAPS-12g).
       ('learning_path_progress', 0::bigint),
       ('learning_path_steps', 0::bigint),
       ('library_entries', 0::bigint),
       -- Link preview cards: staff only; visitors get a card's file through get_link_preview() (NEWLOOK-13b).
       ('link_card_files_to_delete', 0::bigint),
       ('link_cards', 0::bigint),
       -- Genre and tag page backgrounds: staff choices read through list_page_background() (G12b).
       ('list_page_backgrounds', 0::bigint),
       -- The line under a genre or tag page's title: website staff only; visitors read list_page_line() (BOOKS-A06).
       ('list_page_lines', 0::bigint),
       -- Live sessions: staff content read through a function; a member's own reminders (GAPS-12h).
       ('live_session_reminders', 0::bigint),
       ('live_sessions', 0::bigint),
       ('legal_document_versions',
        (select count(*) from public.legal_document_versions where published_at <= now())),
       ('legal_documents', (select count(*) from public.legal_documents)),
       ('manual_age_checks', 0::bigint),
       ('markets', (select count(*) from public.markets)),
       ('member_hints', 0::bigint),
       ('member_last_active', 0::bigint),
       ('messages', 0::bigint),
       ('moderated_items', 0::bigint),
       ('moderator_mail_messages', 0::bigint),
       ('moderator_mail_threads', 0::bigint),
       -- The twelve moods a writer can tick, for story settings and the filters (MOODS-1).
       ('moods', (select count(*) from public.moods)),
       ('name_languages', 0::bigint),
       ('name_meaning_words', 0::bigint),
       ('notification_email_settings', 0::bigint),
       ('notifications', 0::bigint),
       ('on_call_alerts', 0::bigint),
       ('on_call_rota', 0::bigint),
       ('page_search_overrides', 0::bigint),
       ('paragraph_shares', 0::bigint),
       ('parental_consents', 0::bigint),
       ('phone_addresses', 0::bigint),
       ('picture_checks', 0::bigint),
       -- Totals behind a key: visitors get them only through platform_totals() (S1-E1-17).
       ('platform_total_answers', 0::bigint),
       ('platform_total_calls', 0::bigint),
       -- Staff changes to a member's details: staff with the Users area only (ADMIN-EDIT).
       ('profile_staff_changes', 0::bigint),
       ('profiles', 0::bigint),
       -- Prompt picks: contest staff only; members read hub_prompt_picks() (NEWLOOK-3c).
       ('prompt_picks', 0::bigint),
       -- The public forms' counts: nobody reads them (S1-E10-19).
       ('public_form_sends', 0::bigint),
       ('public_notices', 0::bigint),
       ('push_daily_counts', 0::bigint),
       ('push_outbox', 0::bigint),
       ('quote_cards', 0::bigint),
       -- A private reading goal is the reader's only (NEWLOOK reading goal).
       ('reading_goals', 0::bigint),
       -- A private reading streak is the reader's only (IDEAS-1b).
       ('reading_habits', 0::bigint),
       -- A reader's lists are theirs; a public one opens through reading_list() only (GAPS-6).
       ('reading_list_stories', 0::bigint),
       ('reading_lists', 0::bigint),
       ('reading_minutes', 0::bigint),
       ('reading_positions', 0::bigint),
       -- What someone said they like is theirs only (S1-E2-06).
       ('reading_preferences', 0::bigint),
       -- How someone likes to read is theirs only (S1-E4-02).
       ('reading_settings', 0::bigint),
       ('rate_limit_events', 0::bigint),
       -- The counties are reference data for the onboarding drop-down (S1-E2-06).
       ('regions', 42::bigint),
       -- Where someone was in a story is theirs only (design books item 17).
       ('remembered_places', 0::bigint),
       ('removed_passages', 0::bigint),
       ('report_detail_requests', 0::bigint),
       ('report_reason_tiers', 0::bigint),
       ('reports', 0::bigint),
       ('reserved_names', 0::bigint),
       -- The record of each night's clean-up is for owner and admin only (S1-E13-04).
       ('retention_runs', 0::bigint),
       ('retired_certificate_codes', 0::bigint),
       ('safeguarding_referrals', 0::bigint),
       ('safety_contact_checks', 0::bigint),
       ('safety_contact_gaps', 0::bigint),
       ('safety_contacts', (select count(*) from public.safety_contacts)),
       ('sanctions', 0::bigint),
       -- Search totals: the owner and admins only (SEARCH-2e).
       ('search_counts', 0::bigint),
       -- The words stories use, for "Did you mean": staff only (SEARCH-2a).
       ('search_words', 0::bigint),
       ('settings', (select count(*) from public.settings where is_public)),
       ('sign_in_failures', 0::bigint),
       -- Scrambled sign-up IPs: moderation staff only (ADMIN-2f2).
       ('sign_up_ips', 0::bigint),
       -- The sitemap's hourly copy: visitors read it only through sitemap_file() (SITEMAP-1).
       ('sitemap_rows', 0::bigint),
       -- Members a space has blocked: its owner and moderators only, through functions (BOOKS-7).
       ('space_blocks', 0::bigint),
       -- Notes with requests to join a space: each writer's own (IDEAS-3d).
       ('space_join_notes', 0::bigint),
       -- Spaces and their members: read only through functions, by the age rules (FORUMS-2a).
       ('space_members', 0::bigint),
       ('space_moderation_log', 0::bigint),
       ('spaces', 0::bigint),
       -- Sponsors and campaigns: owner and admin only; readers get live ads through page_ads() (SPONSORS-b1).
       ('sponsor_campaigns', 0::bigint),
       ('sponsors', 0::bigint),
       -- Custom staff roles, their areas and holders: owner and admin only (S1-E11-33).
       ('staff_custom_role_areas', 0::bigint),
       ('staff_custom_role_holders', 0::bigint),
       ('staff_custom_roles', 0::bigint),
       ('staff_interns', 0::bigint),
       ('staff_languages', 0::bigint),
       ('staff_permissions', 0::bigint),
       -- A staff member's own pins and recent records: their own row only (S1-E11-42).
       ('staff_preferences', 0::bigint),
       ('staff_role_areas', 0::bigint),
       ('staff_roles', 0::bigint),
       ('statements_of_reasons', 0::bigint),
       ('stories', 0::bigint),
       ('story_archives', 0::bigint),
       ('story_bible_entries', 0::bigint),
       ('story_bible_sections', 0::bigint),
       ('story_character_fields', 0::bigint),
       ('story_character_relationships', 0::bigint),
       ('story_characters', 0::bigint),
       ('story_country_scores', 0::bigint),
       ('story_events', 0::bigint),
       ('story_ideas', 0::bigint),
       ('story_likes', 0::bigint),
       ('story_marketing', 0::bigint),
       -- A classic's missing parts: staff only; readers go through story_missing_parts() (B21).
       ('story_missing_parts', 0::bigint),
       -- Pairs of stories finished by the same readers: totals for suggestions, staff only (S1-E15-06).
       ('story_pairs', 0::bigint),
       ('story_plan_acts', 0::bigint),
       ('story_plans', 0::bigint),
       -- Daily ranks for the Featured screen: staff with the Featured area only (LOOK-4a).
       ('story_rank_snapshots', 0::bigint),
       ('story_restrictions', 0::bigint),
       ('story_revisions', 0::bigint),
       -- The copy behind the rows of stories, and when it was written: read only by browse_stories()
       -- (S1-E5-26).
       ('story_row_entries', 0::bigint),
       ('story_row_refreshes', 0::bigint),
       ('story_scores', 0::bigint),
       -- Stored search rows: staff only, visitors search through browse_stories() (QA-2a).
       ('story_search_documents', 0::bigint),
       -- Stories whose search words wait to be written: staff only (S1-E18-16).
       ('story_search_waiting', 0::bigint),
       -- Each story's search words: staff only (SEARCH-2a).
       ('story_search_words', 0::bigint),
       -- A writer's series and their books: the writer and moderators only; visitors read
       -- public_series() (PREMIUM-2a).
       ('story_series', 0::bigint),
       -- Which series items a book uses: the writer only (PREMIUM-2b).
       ('story_series_item_uses', 0::bigint),
       ('story_series_stories', 0::bigint),
       ('story_tags', 0::bigint),
       -- Calls for submissions: contest staff only, members through writers_hub_calls() (GAPS-12d).
       ('submission_calls', 0::bigint),
       -- Support tickets: support staff only, members through functions (ADMIN-2h1).
       ('support_canned_replies', 0::bigint),
       ('support_ticket_emails', 0::bigint),
       ('support_ticket_events', 0::bigint),
       ('support_ticket_messages', 0::bigint),
       ('support_tickets', 0::bigint),
       ('tag_names', (select count(*) from public.tag_names)),
       ('tags', (select count(*) from public.tags where status = 'approved')),
       ('teacher_checks', 0::bigint),
       -- Followed genres and tags: the member's own (BOOKS-A06).
       ('topic_follows', 0::bigint),
       ('username_approvals', 0::bigint),
       ('username_word_lists', 0::bigint),
       -- The waiting list: each person's own entry and owner and admin (WAITLIST-1).
       ('waitlist_entries', 0::bigint),
       -- To follow this week: staff with the Featured area only; visitors read writers_to_follow_now() (user story 1.4).
       ('writer_follow_picks', 0::bigint),
       ('writer_ranks', 0::bigint),
       -- Writer of the week: the picked writer and contest staff only, members through writers_hub_spotlight() (GAPS-12e).
       ('writer_spotlights', 0::bigint),
       -- Words per day: the writer only (GAPS-12f).
       ('writing_days', 0::bigint),
       -- The writing days' target, month goal and streak choice: the member only (NEWLOOK-3c).
       ('writing_habits', 0::bigint),
       ('writing_prompts', 0::bigint)
     ) as expected (table_name, visible_rows) order by 1 $$,
  'a signed-out visitor sees only public flags, settings, markets, published legal documents, languages, categories, genres, moods, tags, counties and age rules by country, nothing else'
);

select * from finish();

rollback;
