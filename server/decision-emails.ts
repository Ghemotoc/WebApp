/**
 * The decision emails to people who used the public report form (story S1-E10-04; DSA art. 16(5):
 * the notifier is told the decision; Regulation (EU) 2021/784 art. 3(6): the authority is told
 * the removal and its time).
 *
 * Why it runs from a moderator's click: Cloudflare Pages has no scheduler, so the case page calls
 * POST /api/decision-emails right after a decision, and the queue's "Send waiting decision emails"
 * button catches any that failed. The request carries the moderator's own sign-in token, so the
 * database decides what they may send (admin_due_decision_emails() checks moderation staff and
 * safeguarding); no service key is used.
 *
 * What it does, in order:
 * 1. reads the due emails through admin_due_decision_emails() as the moderator;
 * 2. sends each in the notifier's language: the outcome only ("removed", "acted on" or "no
 *    breach found"), never someone else's sanction; an authority's order gets its own words;
 * 3. marks the ones that left with admin_mark_decision_emails_sent(), so a failed one stays due.
 * Never logged: the addresses or the notices (CLAUDE.md rule 12). The words are in email.json and
 * staff can edit them (S1-E11-19, S1-E18-03).
 * Who calls it: functions/api/decision-emails.ts on Cloudflare, server/pages-functions-plugin.ts
 * locally.
 */
import type { EmailSender, OutgoingEmail, SendEmail } from './contact';
import { emailWordsFor, type ReadEmailText } from './email-reader';
import { formatReceiptTime } from './notice';
import { withLetterLayout } from './letter-email';

/** What the handler needs from its surroundings. */
export interface DecisionEmailOptions {
  supabaseUrl: string;
  anonKey: string;
  supportEmail: string;
  productName: string;
  /** VITE_BRAND_COMPANY_NAME and the company's site, for the layout's footer. */
  companyName?: string;
  companySiteUrl?: string;
  sendEmail: SendEmail;
  /** The staff's wording of the emails (S1-E11-19); left out, the file text is used. */
  readOverrides?: (locale: string) => Promise<Map<string, string>>;
}

/** One due email, as admin_due_decision_emails() answers it. */
export interface DueDecisionEmail {
  notice_id: string;
  reference: string;
  kind: 'notice' | 'removal_order';
  language: string;
  notifier_email: string;
  outcome: 'removed' | 'acted' | 'no_action';
  decided_at: string;
}

/** The text of each outcome in email.json: to a person who reported, and to an authority. */
const outcomeKeys: Record<DueDecisionEmail['kind'], Record<DueDecisionEmail['outcome'], string>> = {
  notice: { removed: 'removed', acted: 'acted', no_action: 'noAction' },
  removal_order: { removed: 'orderRemoved', acted: 'orderActed', no_action: 'orderNoAction' },
};

/**
 * The email for one due decision ("noticeDecision" in email.json, S1-E18-03).
 *
 * @param due - the notice, its language and the outcome
 * @param read - the words in the notifier's language
 * @returns the email to send
 */
export function decisionEmail(due: DueDecisionEmail, read: ReadEmailText): OutgoingEmail {
  const values = {
    reference: due.reference,
    outcome: read(`noticeDecision.${outcomeKeys[due.kind][due.outcome]}`),
    time: formatReceiptTime(due.decided_at, due.language),
  };
  const body = due.kind === 'removal_order' ? 'noticeDecision.order' : 'noticeDecision.notice';
  return {
    to: due.notifier_email,
    subject: read('noticeDecision.subject', values),
    text: [read(body, values), read('signOff')].join('\n\n'),
  };
}

/**
 * Calls one of the database's functions as the signed-in moderator.
 *
 * @param name - the function's name
 * @param body - its arguments
 * @param token - the moderator's sign-in token
 * @param options - where the database is
 * @returns the response, or null when the database couldn't be reached
 */
async function callAsModerator(
  name: string,
  body: Record<string, unknown>,
  token: string,
  options: DecisionEmailOptions,
): Promise<Response | null> {
  return fetch(`${options.supabaseUrl}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: options.anonKey,
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  }).catch(() => null);
}

/**
 * Sends each email, carrying on past a failure.
 *
 * @param dueEmails - what is due
 * @param options - the inbox, the names, the site's address (for the logo) and how to send
 * @returns the IDs of the notices whose email left
 */
async function sendEach(
  dueEmails: DueDecisionEmail[],
  options: DecisionEmailOptions & { siteUrl: string },
): Promise<string[]> {
  const from: EmailSender = { name: `${options.productName} team`, email: options.supportEmail };
  const sentIds: string[] = [];
  for (const due of dueEmails) {
    try {
      // The plain text and the branded layout (server/letter-email.ts).
      const { read } = await emailWordsFor(due.language, options);
      const email = withLetterLayout(decisionEmail(due, read), due.language, options);
      await options.sendEmail(email, from);
      sentIds.push(due.notice_id);
    } catch {
      // It stays due; the queue's button tries again.
    }
  }
  return sentIds;
}

/**
 * Answers POST /api/decision-emails.
 *
 * @param request - the request, with the moderator's token in Authorization
 * @param options - the database, the inbox and how to send
 * @returns 200 with { sent, failed }; 401 without a token; 403 when the database refuses the
 *   caller; 503 when the database can't be reached
 * Errors: none thrown; nothing is logged (CLAUDE.md rule 12).
 */
export async function handleDecisionEmails(
  request: Request,
  options: DecisionEmailOptions,
): Promise<Response> {
  const json = (body: unknown, status: number) =>
    new Response(JSON.stringify(body), {
      status,
      headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
    });
  // Step 1: the moderator's own token; the database checks what it allows.
  const token = (request.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '');
  if (token === '') return json({ error: 'signed_out' }, 401);
  // Step 2: what is due.
  const dueResponse = await callAsModerator('admin_due_decision_emails', {}, token, options);
  if (dueResponse === null) return json({ error: 'unavailable' }, 503);
  if (!dueResponse.ok) return json({ error: 'forbidden' }, 403);
  const dueEmails = (await dueResponse.json()) as DueDecisionEmail[];
  // Step 3: send, then mark only what left.
  const sentIds = await sendEach(dueEmails, { ...options, siteUrl: new URL(request.url).origin });
  if (sentIds.length > 0) {
    const marked = await callAsModerator(
      'admin_mark_decision_emails_sent',
      { notice_ids: sentIds },
      token,
      options,
    );
    if (marked === null || !marked.ok) return json({ error: 'unavailable' }, 503);
  }
  return json({ sent: sentIds.length, failed: dueEmails.length - sentIds.length }, 200);
}
