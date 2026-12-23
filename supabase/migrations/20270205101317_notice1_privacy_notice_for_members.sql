-- NOTICE-1: the site notice about the Privacy notice shows only to signed-in members (Robert,
-- 22 Dec 2026, 23:23 UTC: "I am not logged in, but I get that banner there, which should not be
-- applicable").
--
-- What it does: sets "audience": "members" on every notice whose key starts with "privacy-notice-"
-- (today only privacy-notice-1-6), keeping its words, link and dates. A notice with no audience
-- stays for everyone.
-- Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
-- website_content('notice'), shown by NoticeStrip, which checks the audience. The words are public
-- (the Privacy notice itself is), so this is about who needs to see them, not a secret to protect.
-- Running it twice changes nothing.
update public.cms_versions
set content = content || '{"audience": "members"}'::jsonb
where content_kind = 'notice'
  and entry_key like 'privacy-notice-%'
  and content ->> 'audience' is distinct from 'members';
