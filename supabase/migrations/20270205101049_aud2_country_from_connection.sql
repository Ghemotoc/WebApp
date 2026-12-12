-- AUD-2: nobody is asked for a country any more, and members can no longer change it themselves.
--
-- Decision: Robert, 12 Dec 2026, 05:21 UTC (AUDIT thread): "the country you live in should not
--   show because we still guess the location based on the location where the account is being
--   made"; hiding it with a VPN is the member's own risk and part of the terms. Terms of use 1.1
--   and the Privacy notice 1.1 (LEGAL, PR #843) say "We don't ask which country you live in" and
--   "If you move or we got your country wrong, tell us through Contact us", so staff still
--   correct it on request (admin_set_member_detail(), ADMIN-EDIT).
--
-- What it changes: set_my_country() is no longer open to members, because Settings › Account
--   loses its country picker (the screen side of AUD-2). The function stays for the record.
--   The sign-up form no longer sends a typed country, so create_profile_from_sign_up() takes the
--   country from the signed connection token only (verified_signup_country(), S1-E2-10).
-- What follows in AUD-2b: the database ignores a typed "country" in sign-up data sent outside the
--   form, the region with its own age law comes from the connection (cf.region), and an unknown
--   connection (XX, Tor) gets the strictest rule.
-- Personal data: nothing new. The IP address is never stored (CLAUDE.md rule 12).

revoke execute on function public.set_my_country(text, text) from public, anon, authenticated;

comment on function public.set_my_country(text, text) is
  'Retired for members (AUD-2; Robert, 12 Dec 2026): the country comes from the connection at sign-up, and staff correct it on request through admin_set_member_detail().';
