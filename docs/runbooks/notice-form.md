# The public report form: what to set up by hand (S1-E10-02)

The form at `/report` posts to `/api/notice`, a Cloudflare Pages Function that signs the notice
and saves it through `submit_public_notice()`, then emails the acknowledgement through Brevo. The
database refuses any notice not signed with the shared secret, so the bot check can't be skipped by
calling the database directly. Three things are set by hand, once per environment.

## 1. The shared secret

1. Make a long random value (for example a 64-character password from the password manager).
   Keep it there; it is never written into the repository.
2. Supabase dashboard → the staging project → SQL Editor → New query →
   `select vault.create_secret('<the value>', 'public_notice_secret');` → Run.
   (To change it later: `select vault.update_secret(id, '<new value>') from vault.secrets where name = 'public_notice_secret';`.)
3. Cloudflare: Workers & Pages → the Pages project → Settings → Variables and Secrets → Add →
   type Secret, name `NOTICE_SECRET`, the same value, for Production (and Preview if previews
   should accept notices).
4. Redeploy. Without the secret the form says "We couldn't save the report just now" and gives
   the support address.

`BREVO_API_KEY` is the same key the Contact us form uses (`docs/runbooks/contact-form.md`).

## 2. The limits

Two limits work together, and neither closes the form for everyone at once.

**In the database (S1-E10-19).** Every notice and every removal order is saved, whatever the count
says, and an order always alerts the person on call and the support inbox (DSA art. 16; Regulation
(EU) 2021/784). Past the limit only the receipt to the typed address stops, so nobody can fill a
stranger's inbox through this form. The page then shows the reference and the support address. The
count is the same as for Contact us: by address (5 an hour, 10 in 24 hours) and by connection (20 an
hour, 60 in 24 hours), changed in Staff → Settings, under Abuse. The connection counts only when
`IP_SCRAMBLE_SECRET` is set on Cloudflare; the address counts always.

**At Cloudflare.** One rule is live on the zone `ghemotoc.tech` (Security → WAF → Rate limiting rules):

- Expression: `(http.request.uri.path eq "/api/notice")`, counted per `IP`.
- Rate: `3` requests in `10 seconds`. Action: `Block` for `10 seconds`.

A person never meets it. Someone who does sees "Couldn't save the report" with the support address,
and can send again ten seconds later. Neither limit keeps an IP address.

## 3. Check it worked

Open `/report` on staging, choose "Removal order from an authority", fill it with your own email
and an address like `/u/<a test username>`, and send. You get the acknowledgement with a `TCO-`
reference and the time of receipt; the support inbox gets `[TCO-…] Removal order received: act
within one hour`; the staff queue shows it under "Removal orders received in the last 7 days".
Close the case afterwards.
