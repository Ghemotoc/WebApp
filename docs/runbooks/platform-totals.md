# Platform totals: ask for a number with a key

Written by S1-E1-17 (23 Dec 2026). The team can read five totals without running SQL. They are
counted by two jobs in the database and stored; a call reads the newest stored answer and nothing else.
A sixth question, `reports_waiting` (S1-E10-44), is counted when it is asked and never stored.

## The questions

| Name | Answer | Counted |
| --- | --- | --- |
| `members` | members in total, new in the last 7 and 30 days | every night |
| `works` | works by members, new in the last 7 and 30 days, and classics | every night |
| `constant_writers` | members who wrote in at least 3 of the last 4 weeks, published or not: one total | every night, with its own switch |
| `database_size` | the size of the database, our ten largest tables, the longest work running now in minutes | every hour |
| `night_jobs` | for each scheduled job: failures in 7 days, the last failure, whether it ran out of time | every hour |
| `reports_waiting` | two values, each `true` or `false`: `urgent_report_waiting` and `report_late` | when asked, stored nowhere |

A count of 1 to 4 people, or of their works, reads "fewer than 5". An answer never holds a name, an ID,
an address, a text by a member or the text of an error. A new question is a migration that the SECURITY
and PRIVACY threads read first.

`reports_waiting` gives no number, no reference, no kind of report and no person. `urgent_report_waiting`:
an open case with a deadline of an hour or a day, or a message from the public form that is as urgent and has
no case yet. `report_late`: any other open case past its deadline, or any other message that has waited more
than 7 days without a case. Don't write the answer in a file, a document or a log. Any other `status`, and an
error, means "we don't know", never "no".

## Switch it on, by hand, once

1. Make a key of 32 random bytes on your own computer: `openssl rand -hex 32`. Never paste it in a chat.
2. Save it in the Supabase Vault with the name `platform_totals_key`. A key under 43 characters opens nothing.
3. Save the same key where the callers' network adds it to the request as the header `x-platform-totals-key`.
4. In Staff › Settings, switch on `platform_totals`. The first sizes are there within the hour, the first
   totals the next morning. Until then the answer is `not_ready`.
5. Switch on `constant_writers_count` only once Privacy notice 1.3 is live, because the notice names
   this count (GDPR art. 13(3)).

## Ask

A POST (a GET gives an error) to the database's public address, with the public (anon) key and nobody signed in. The name of
the question goes in the body, the key only in its header, because addresses and bodies can end up in logs.

```
curl -s "$SUPABASE_URL/rest/v1/rpc/platform_totals" \
  -H "apikey: $SUPABASE_ANON_KEY" -H "Content-Type: application/json" \
  -H "x-platform-totals-key: $PLATFORM_TOTALS_KEY" \
  -d '{"question_name": "members"}'
```

| `status` | Meaning |
| --- | --- |
| `ok` | `answer` holds the totals and `counted_at` says when they were counted |
| `not_ready` | nothing is counted yet, or this count is switched off |
| `unknown_question` | the name is not on the list |
| `limit_reached` | 200 calls were answered today, Romanian time |
| `refused` | no key, a wrong key, or the switch is off. It never says which |

## If something is wrong

- **Close it:** switch off `platform_totals`. Every call is then refused and the jobs count nothing.
- **The key may be known to someone:** replace it in the Vault first, then where the callers' network keeps it.
- **An old `counted_at`:** the job failed. Ask `night_jobs`, or look as `scheduled-jobs.md` says.
