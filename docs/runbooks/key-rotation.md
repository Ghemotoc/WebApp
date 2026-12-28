# The keys: setting them up and changing them (S1-E1-22)

This page lists the keys of the website, its database and its outside services that a person sets by
hand, where each one lives and how to change it. It holds names only. The values live in the
password manager and never go in the repository, an issue, a pull request or a chat.

Not covered yet: Supabase's own API keys and database password, Cloudflare's API tokens and the
secrets in GitHub Actions.

## 1. The places

| Place | How to get there |
| --- | --- |
| Cloudflare | Workers & Pages → the Pages project → Settings → Variables and Secrets → Add → type Secret |
| Vault (Supabase) | Supabase dashboard → the project → SQL Editor → New query, with the two commands in section 3 |
| Edge Function secrets (Supabase) | The Edge Functions page of the dashboard. `npx supabase secrets set` works too, but a value typed in a Terminal command stays in that computer's command history |
| Auth hook (Supabase) | Supabase dashboard → Authentication → Hooks |

A new value on Cloudflare works only after the next deploy.

## 2. The Send Email hook: `SEND_EMAIL_HOOK_SECRET`

Supabase Auth hands every sign-up, log-in, reset and change-of-email message to `/api/send-email`,
which sends it through Brevo (`functions/api/send-email.ts` → `server/send-email.ts`, S1-E11-19).
Supabase signs each call with this secret, and our function refuses a call with a wrong signature.
Supabase makes this value. It is not in the Vault.

To set it up:

1. Check that `BREVO_API_KEY` is on Cloudflare (`contact-form.md`, section 1).
2. Supabase → Authentication → Hooks → add the Send Email hook, type HTTPS, with the address
   `https://<site>/api/send-email`. Generate the secret and copy all of it. It starts with
   `v1,whsec_`. Don't switch the hook on yet.
3. Cloudflare → add the Secret `SEND_EMAIL_HOOK_SECRET` with that value, for Production. Redeploy.
4. Switch the hook on in Supabase.
5. Check it: ask for a log-in link with your own address. The email arrives with our own wording.

To change it: generate a new secret in Supabase, put it on Cloudflare straight away and redeploy.
Our function knows one secret at a time, so **no sign-up, log-in or reset email leaves between those
two steps**. Do it at a quiet hour, then repeat the check in step 5. If the emails must go out while
something is wrong, switch the hook off: Supabase then sends its own templates
(`supabase/templates/`) through Brevo's mail server (SMTP, section 4).

## 3. Keys that must be the same in two places

Our server signs what it saves, or the database signs its call to our server. The other side checks
it with the same value, so both places must hold the same one.

| On Cloudflare | In the Vault | What it is for |
| --- | --- | --- |
| `SIGNUP_CONTEXT_SECRET` | `signup_context_secret` | The country and region at sign-up, and the abuse image check |
| `AGE_CHECK_SECRET` | `age_check_secret` | The age check's result |
| `PARENTAL_CONSENT_SECRET` | `parental_consent_secret` | A parent's or guardian's answer, also for data requests |
| `TEACHER_CHECK_SECRET` | `teacher_check_secret` | The Teacher badge's link to a school address |
| `PICTURE_CHECK_SECRET` | `picture_check_secret` | The picture check's answer (`picture_check` flag) |
| `NOTICE_SECRET` | `public_notice_secret` (**another name**) | The public report form (`notice-form.md`) |
| `SUPPORT_TICKET_SECRET` | `support_ticket_secret` | Contact us and support emails (`contact-form.md`, section 4) |
| `EMAIL_WORKER_KEY` | `email_worker_key`, with `email_worker_url` | Every email the database starts (`scheduled-jobs.md`) |
| `MEANING_WORKER_KEY` | `meaning_worker_key`, with `meaning_worker_url` | Search by meaning (`semantic_search` flag) |

Two pairs live in Supabase alone, between the Edge Function secrets and the Vault:

| Edge Function secret | In the Vault | What it is for |
| --- | --- | --- |
| `LINK_CARD_WORKER_KEY` | `link_card_worker_key`, with `link_card_worker_url` | Drawing the link preview cards |
| `STORAGE_SWEEP_KEY` | `storage_sweep_key`, with `storage_sweep_url` | Deleting stored files that nothing uses any more |

To set up a pair:

1. Make a long random value, for example `openssl rand -hex 32`. Use a new one for each pair. Save
   it in the password manager under the Cloudflare name.
2. Vault: `select vault.create_secret('<the value>', '<vault name>');`
   Then delete the query from the SQL Editor, so the value is not saved there.
3. Cloudflare (or the Edge Function secrets): add the first name with the same value.
4. Redeploy Cloudflare, then try the feature once.

To change a pair, do the same, with this command in step 2:

```sql
select vault.update_secret(id, '<new value>') from vault.secrets where name = '<vault name>';
```

Then delete the query from the SQL Editor, so the value is not saved there.

Between step 2 and the end of the deploy the two values differ, so that feature refuses what it
gets. Change one pair at a time, at a quiet hour, and try the feature afterwards.

To see which names exist, without any value: `select name from vault.secrets order by name;`

## 4. Keys that live in one place

| Key | Place | Before changing it |
| --- | --- | --- |
| `BREVO_API_KEY` | Cloudflare | Make the new key in Brevo, change Cloudflare, redeploy, test, then delete the old key in Brevo |
| Brevo's SMTP login and SMTP key | Supabase → Authentication → Emails → SMTP Settings, with the server `smtp-relay.brevo.com` and port `587` | Not the same value as `BREVO_API_KEY`. Supabase uses it for its own emails while the Send Email hook is off (section 2). Make the new SMTP key in Brevo, save it in Supabase, then delete the old one |
| `SUPPORT_INBOUND_KEY` | Cloudflare, and in the webhook address at Brevo | Change both (`contact-form.md`, section 5) |
| `DIDIT_API_KEY`, `DIDIT_WEBHOOK_SECRET` | Cloudflare | Didit makes both values (ADR 0010) |
| `CANVA_CLIENT_SECRET` | Cloudflare | Canva makes the value |
| `CANVA_TOKEN_KEY` | Cloudflare | It encrypts the writers' Canva connections. After a change they must connect again |
| `IP_SCRAMBLE_SECRET` | Cloudflare | Scrambled addresses from before and after the change no longer match, so the limits start counting again |
| `banned_email_secret` | Vault | **Don't change it.** The saved codes of banned addresses can't be made again, so they would stop matching |
| `platform_totals_key` | Vault | `platform-totals.md` |
| `staff_email_domain` | Vault | Not a key but a setting. Read `staff-sign-in.md` first |

## 5. If a value may have been seen by someone else

1. Tell the person responsible for security and the person responsible for privacy at once. Don't
   wait for the change to be done: the 72 hours in GDPR art. 33 count from the moment we know of a
   breach.
2. Change it straight away, with the steps above. If an outside service made the value (Brevo, Didit,
   Canva), cancel the old one there as soon as the new one works. If the value was in a commit,
   removing the line is not enough: the value must change.
3. Check that the old value is refused and the feature works.
4. After a Cloudflare key, check the live site, then delete the older deployments of the Pages
   project. There is then no older version to go back to.

One exception: don't change `banned_email_secret`. Tell the two people in step 1 and let them decide.
