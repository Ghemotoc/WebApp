# Time zone

Keeps the time zone of a signed-in member's device, so quiet hours, reminders and reading days follow their own clock (S1-E7-04).

- `components/TimeZoneKeeper.tsx`: draws nothing; AppLayout shows it once.
- `hooks/useSaveTimeZone.ts`: sends the zone once per visit, only while the `member_time_zone` switch is on.
- `api/timeZone.ts`: calls `save_my_time_zone()`.

Privacy (Vera, 23 Dec 2026): only the latest zone name is kept, only the member can read it, and it is never used for the country, age rules, moderation, statistics or ads.
