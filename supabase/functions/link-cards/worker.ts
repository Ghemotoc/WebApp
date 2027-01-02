/**
 * The link-cards worker: draws the link preview cards that are due and keeps them as files
 * (NEWLOOK-13b; Robert, 11 Dec 2026, 07:01 UTC: "Supabase, on each change").
 *
 * What it does, in order, for each call from the database:
 * 1. refuses any call without the worker key (LINK_CARD_WORKER_KEY here, link_card_worker_key in
 *    the Vault);
 * 2. asks the database which cards are due (link_card_worker_claim()), with what each may show;
 * 3. deletes at once the files of cards that may no longer exist (a story deleted or hidden, a
 *    profile closed or turned under 18);
 * 4. draws each due card, with the writer's own cover where a visitor may see it (own-cover.ts), checks it is a PNG under 600 KB (board P07: WhatsApp's limit) and
 *    uploads it under a new random name (apps keep a link's old card a while). A card that fails
 *    (its drawing throws, or the picture or the upload is refused) is logged by its kind and
 *    handed back as failed; once the call has spent its drawing time, the cards left are handed
 *    back undrawn, so one heavy card can't take the call past the processor limit (LINKCARDS-V88);
 * 5. points the cards at their new files (link_card_worker_save()), which also lets go of the
 *    failed and undrawn ones, and deletes the drawings the database didn't take, because the
 *    details changed while they were drawn;
 * 6. when its batch was full or cards were handed back undrawn, calls the function again for the
 *    next one, so batches run one after another and never several at once.
 * Never logged: titles, names, file names or keys (CLAUDE.md rule 12); only counts, a card's kind
 * and the drawing library's own error message.
 * Who calls it: index.ts in this folder, which the database calls every 2 minutes through pg_net
 * (run_link_card_worker(), job run-link-card-worker). Tested by worker.test.ts with a fake
 * drawing and a fake fetch.
 */
import { cardAltText, cardTreeFor } from './drawings.ts';
import { canDrawCard } from './can-draw.ts';
import { drawableSigns } from './drawable-signs.ts';
import { ownCoverPath, withOwnCover, type OwnCoverOptions } from './own-cover.ts';
import type { CardBrand, CardDetails, CardNode, CardWordsByLanguage } from './cards.ts';

/** The public bucket the cards live in (migration 20270205101029). */
export const CARD_BUCKET = 'link-cards';

/** The largest card file (board P07: WhatsApp shows no picture over 600 KB). */
export const MAX_CARD_BYTES = 600 * 1024;

/**
 * How many cards one call claims and draws. An Edge Function call has about 2 s of processor time
 * and a card takes up to 300 ms with its fonts and the cat; Mac tests hit the limit (546
 * WORKER_LIMIT) with 25 a call and, now and then, with 6, and when several calls ran at once. So
 * the calls run one after another (each one asks for the next, see handleLinkCards), 4 cards each.
 * A call the limit stops leaves its cards claimed for 5 minutes, then a later run takes them again.
 */
export const CARDS_A_CALL = 4;
/**
 * The cards the first call of a fresh copy of the function draws: loading the fonts and the
 * drawing library takes processor time of its own, and a cold call of 4 hit the limit (Mac job BS).
 * One since LINKCARDS-V88: a cold call that claimed both site cards (the heaviest drawing, two
 * covers with their shadows) was stopped by the limit and left them claimed (12 Dec 2026, 16:20 UTC).
 */
export const CARDS_FIRST_CALL = 1;

/**
 * How long one call may spend drawing before it hands the rest of its cards back undrawn, in
 * milliseconds of the clock. The processor limit is about 2 s; drawing is nearly all processor
 * time, so the clock is a fair stand-in. The first card is always drawn.
 */
export const DRAWING_BUDGET_MS = 1200;

/**
 * After how many failures in a row a card leaves the writer's own cover out. The third try is the last one
 * (link_card_worker_claim()). Not earlier, because a call that the processor limit stops counts as a
 * failure for each of its cards, whichever card was too heavy.
 */
const FAILURES_BEFORE_PLAIN_TRY = 2;

/** One card the database says is due. */
export interface DueCard {
  card_id: string;
  version: string;
  details: CardDetails;
  /** How often drawing this card has failed in a row; the last try leaves out the writer's own cover. */
  failures?: number;
}

/** What the worker needs from its host. */
export interface WorkerOptions extends OwnCoverOptions {
  workerKey: string | undefined;
  brand: CardBrand | null;
  /** The card words of each language. */
  wordsByLanguage: CardWordsByLanguage;
  /** Turns a card's tree into PNG bytes (satori and resvg in index.ts; a fake in the tests). */
  draw: (tree: CardNode) => Promise<Uint8Array>;
  /** A new file name; crypto.randomUUID() in index.ts. */
  newName: () => string;
  /** How many cards this call claims (CARDS_A_CALL, or CARDS_FIRST_CALL in a fresh copy). */
  batchSize?: number;
  /**
   * Runs the drawing after the answer is sent (EdgeRuntime.waitUntil in index.ts), so pg_net's
   * call never waits on it and never times out. Without it (the tests) the call waits and answers
   * with the counts.
   */
  runLater?: (task: Promise<unknown>) => void;
  /** Asks the function for the next batch once this one is done (index.ts calls itself). */
  callNext?: () => Promise<unknown>;
  /** The clock in milliseconds, for the drawing budget; Date.now by default (a fake in the tests). */
  now?: () => number;
}

/** How a run went. */
export interface WorkerResult {
  drawn: number;
  /** Cards whose words use letters the fonts lack: kept without a picture. */
  undrawable: number;
  saved: number;
  failed: number;
  /** Cards handed back undrawn because the call had spent its drawing time. */
  released: number;
  withdrawn: number;
}

/** One drawn card, ready to save. */
interface DrawnCard {
  card_id: string;
  version: string;
  file_path: string;
  alt_text: string;
}

/** A card that can't be drawn, saved without a picture so it isn't tried again. */
interface UndrawableCard {
  card_id: string;
  version: string;
  undrawable: true;
}

/** A card whose drawing or upload failed: the database lets it go and counts the failure. */
interface FailedCard {
  card_id: string;
  version: string;
  failed: true;
}

/** A card this call had no time left for: the database lets it go for the next call. */
interface ReleasedCard {
  card_id: string;
  version: string;
  released: true;
}

/** Everything one call hands back to link_card_worker_save(). */
type SavedItem = DrawnCard | UndrawableCard | FailedCard | ReleasedCard;

/**
 * The headers every call to the project carries: the service role key (CLAUDE.md rule 2: it
 * lives only in Edge Functions).
 *
 * @param options - the worker's options
 * @returns the headers
 */
function serviceHeaders(options: WorkerOptions): Record<string, string> {
  return {
    apikey: options.serviceRoleKey,
    Authorization: `Bearer ${options.serviceRoleKey}`,
    'Content-Type': 'application/json',
  };
}

/**
 * Calls one of the worker's database functions.
 *
 * @param options - the worker's options
 * @param name - the function's name
 * @param body - its arguments
 * @returns its JSON answer
 * @throws Error when the database answers with an error
 */
async function callDatabase(options: WorkerOptions, name: string, body: unknown): Promise<unknown> {
  const fetchFunction = options.fetchFunction ?? fetch;
  const response = await fetchFunction(`${options.supabaseUrl}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: serviceHeaders(options),
    body: JSON.stringify(body),
  });
  if (!response.ok) throw new Error(`${name} answered ${response.status}`);
  return response.json();
}

/**
 * How long apps and browsers may keep a card's picture. A card's file never changes, so a year is fine. One
 * that may show a writer's own cover has to be able to go, so an hour (S1-E18-61; Vera, 1 Jan 2027).
 */
const CACHE_A_YEAR = 'public, max-age=31536000, immutable';
const CACHE_AN_HOUR = 'public, max-age=3600';

/**
 * Deletes card files from the bucket.
 *
 * @param options - the worker's options
 * @param names - the files
 * @returns true when the call worked (or there was nothing to delete)
 */
export async function deleteCardFiles(options: WorkerOptions, names: string[]): Promise<boolean> {
  if (names.length === 0) return true;
  const fetchFunction = options.fetchFunction ?? fetch;
  const response = await fetchFunction(`${options.supabaseUrl}/storage/v1/object/${CARD_BUCKET}`, {
    method: 'DELETE',
    headers: serviceHeaders(options),
    body: JSON.stringify({ prefixes: names }),
  }).catch(() => null);
  return response?.ok === true;
}

/**
 * Deletes the files that the database has written down for deletion, then tells it that they are gone. A
 * deletion that fails stays written down, so the next call gets the same names again (S1-E18-61).
 *
 * @param options - the worker's options
 * @param names - the files
 */
async function deleteListedFiles(options: WorkerOptions, names: string[]): Promise<void> {
  if (names.length === 0) return;
  if (!(await deleteCardFiles(options, names))) {
    console.error(`link-cards: ${String(names.length)} files could not be deleted; the next call tries again`);
    return;
  }
  // The files are gone. When only this step fails, the next call deletes nothing and says it again.
  await callDatabase(options, 'link_card_worker_files_deleted', { names }).catch(() =>
    console.error('link-cards: the deleted files could not be taken off the list'),
  );
}

/**
 * True when the bytes start with the PNG signature.
 *
 * @param bytes - a drawing
 * @returns true for a PNG
 */
export function isPng(bytes: Uint8Array): boolean {
  const signature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  return signature.every((value, index) => bytes[index] === value);
}

/**
 * Draws one card, with the writer's own cover when there is one (S1-E18-61).
 *
 * @param options - the worker's options
 * @param due - the card
 * @param treeOf - builds the card from its details
 * @returns the PNG bytes
 */
async function drawnCard(options: WorkerOptions, due: DueCard, treeOf: (details: CardDetails) => CardNode): Promise<Uint8Array> {
  // Step 1: the last try leaves the writer's cover out, in case that was the cause.
  const details = (due.failures ?? 0) >= FAILURES_BEFORE_PLAIN_TRY ? due.details : await withOwnCover(options, due.details);
  const bytes = await options.draw(treeOf(details));
  // Step 2: a picture too rich for the limit gives way to the automatic cover.
  if (bytes.length <= MAX_CARD_BYTES || details === due.details) return bytes;
  return options.draw(treeOf(due.details));
}

/**
 * Draws one card and uploads it. Nothing it does can throw: a failure is logged by the card's kind
 * (never its words) and comes back as null, so one card never stops the others in its batch.
 *
 * @param options - the worker's options
 * @param brand - the brand
 * @param due - the card
 * @returns the drawn card, or null when it could not be drawn or kept
 */
export async function drawAndUpload(options: WorkerOptions, brand: CardBrand, due: DueCard): Promise<DrawnCard | null> {
  try {
    // Step 1: the drawing, in the card's language. Building the tree is inside the try too: a
    // card whose words the sizing can't place must fail alone (LINKCARDS-V88).
    // English for a language the database knows before this function does (S1-E18-36).
    const cardWords = options.wordsByLanguage[due.details.language] ?? options.wordsByLanguage.en;
    const bytes = await drawnCard(options, due, (details) => cardTreeFor(details, cardWords, brand));
    if (!isPng(bytes) || bytes.length > MAX_CARD_BYTES) {
      logCardFailure(due, 'the picture was not a PNG under 600 KB');
      return null;
    }
    // Step 2: the file, under a new random name (never a user ID, architecture 1.6). Apps cache a
    // card's picture for a long time, so the file never changes once it is kept.
    const fileName = `${options.newName()}.png`;
    const cacheTime = ownCoverPath(due.details) === null ? CACHE_A_YEAR : CACHE_AN_HOUR;
    const uploaded = await uploadCardFile(options, { fileName, bytes, cacheTime });
    if (!uploaded) {
      logCardFailure(due, 'the upload was refused');
      return null;
    }
    return {
      card_id: due.card_id,
      version: due.version,
      file_path: fileName,
      alt_text: cardAltText(due.details, cardWords, brand.name),
    };
  } catch (error) {
    // Only the error's kind: a drawing library's message may quote the card's words (rule 12).
    logCardFailure(due, error instanceof Error ? `it threw a ${error.name}` : 'it threw');
    return null;
  }
}

/**
 * Uploads one drawn card to the public bucket.
 *
 * @param options - the worker's options
 * @param file - its new random name, the PNG and how long it may be cached
 * @returns true when Storage kept it
 */
async function uploadCardFile(
  options: WorkerOptions,
  { fileName, bytes, cacheTime }: { fileName: string; bytes: Uint8Array; cacheTime: string },
): Promise<boolean> {
  const fetchFunction = options.fetchFunction ?? fetch;
  const response = await fetchFunction(`${options.supabaseUrl}/storage/v1/object/${CARD_BUCKET}/${fileName}`, {
    method: 'POST',
    headers: {
      apikey: options.serviceRoleKey,
      Authorization: `Bearer ${options.serviceRoleKey}`,
      'Content-Type': 'image/png',
      'Cache-Control': cacheTime,
    },
    // A copy on its own ArrayBuffer, the body type fetch takes.
    body: new Uint8Array(bytes),
  }).catch(() => null);
  return response?.ok === true;
}

/**
 * Logs one card that could not be drawn or kept: its kind and the reason, never its words, its
 * file name or a key (CLAUDE.md rule 12).
 *
 * @param due - the card
 * @param reason - what went wrong
 */
function logCardFailure(due: DueCard, reason: string): void {
  console.error(`link-cards: a ${due.details.kind} card could not be drawn: ${reason}`);
}

/**
 * Fills the product name into the words staff wrote as "{{productName}}" (CMS text never holds the
 * name itself, decided 17 Oct 2026, 12:47), as the website does before it shows them (withBrand()).
 *
 * @param due - one due card
 * @param productName - the brand's name
 * @returns the card with the name filled in
 */
export function withProductName(due: DueCard, productName: string): DueCard {
  // JSON-escaped, so a name with a quote or a backslash can't break the details apart.
  const escapedName = JSON.stringify(productName).slice(1, -1);
  const filled = JSON.stringify(due.details).split('{{productName}}').join(escapedName);
  return { ...due, details: JSON.parse(filled) as CardDetails };
}

/**
 * Writes a card's words with signs that the fonts can draw, so no empty box shows (S1-E5-56).
 *
 * @param due - one due card
 * @returns the card, with its signs ready for the drawing and the alt text
 */
export function withDrawableSigns(due: DueCard): DueCard {
  return { ...due, details: JSON.parse(drawableSigns(JSON.stringify(due.details))) as CardDetails };
}

/** What drawing one claim's cards gave, before saving. */
interface DrawingOutcome {
  drawn: DrawnCard[];
  failed: FailedCard[];
  released: ReleasedCard[];
}

/**
 * Draws the cards that can be drawn, one after another (each takes 30 to 300 ms of processor
 * time), until the call has spent its drawing time; the cards left are handed back undrawn. A card with a
 * writer's own cover takes up to twice as long, so it gets a call of its own (S1-E18-61).
 *
 * @param options - the worker's options
 * @param brand - the brand
 * @param drawable - the cards whose letters the fonts hold
 * @returns the drawn, failed and undrawn cards
 */
async function drawWithinBudget(options: WorkerOptions, brand: CardBrand, drawable: DueCard[]): Promise<DrawingOutcome> {
  const now = options.now ?? Date.now;
  const started = now();
  const outcome: DrawingOutcome = { drawn: [], failed: [], released: [] };
  let hasDrawnCover = false;
  for (const due of drawable) {
    // The first card is always drawn; after it, a call that spent its time hands the rest back.
    const hasDrawnOne = outcome.drawn.length + outcome.failed.length > 0;
    const isSpent = now() - started > DRAWING_BUDGET_MS || hasDrawnCover;
    if (hasDrawnOne && (isSpent || ownCoverPath(due.details) !== null)) {
      outcome.released.push({ card_id: due.card_id, version: due.version, released: true });
      continue;
    }
    hasDrawnCover = ownCoverPath(due.details) !== null;
    const card = await drawAndUpload(options, brand, due);
    if (card === null) outcome.failed.push({ card_id: due.card_id, version: due.version, failed: true });
    else outcome.drawn.push(card);
  }
  return outcome;
}

/**
 * Draws every due card of one claim and saves them.
 *
 * @param options - the worker's options
 * @param brand - the brand
 * @param claimedCards - the cards
 * @returns the counts
 */
async function drawDueCards(
  options: WorkerOptions,
  brand: CardBrand,
  claimedCards: DueCard[],
): Promise<Omit<WorkerResult, 'withdrawn'>> {
  const dueCards = claimedCards.map((due) => withDrawableSigns(withProductName(due, brand.name)));
  // Step 1: set aside the cards whose letters the fonts lack; they keep the colour square.
  const undrawable: UndrawableCard[] = dueCards
    .filter((due) => !canDrawCard(due.details))
    .map((due) => ({ card_id: due.card_id, version: due.version, undrawable: true }));
  const drawable = dueCards.filter((due) => canDrawCard(due.details));
  // Step 2: draw the others while the call has time.
  const { drawn, failed, released } = await drawWithinBudget(options, brand, drawable);
  // Step 3: point the cards at their files and let go of the failed and undrawn ones; delete the
  // drawings the database didn't take.
  let saved = 0;
  const items: SavedItem[] = [...drawn, ...undrawable, ...failed, ...released];
  if (items.length > 0) {
    const answer = (await callDatabase(options, 'link_card_worker_save', { items })) as {
      saved: number;
      unused: string[];
    };
    saved = answer.saved;
    await deleteListedFiles(options, answer.unused);
  }
  return {
    drawn: drawn.length,
    undrawable: undrawable.length,
    saved,
    failed: failed.length,
    released: released.length,
  };
}

/**
 * Compares the key a caller gave with the real one, taking the same time whatever they gave
 * (as storage-sweep does).
 *
 * @param given - the key in the call
 * @param expected - the worker key
 * @returns true when they are the same
 */
export function isSameKey(given: string, expected: string): boolean {
  const givenBytes = new TextEncoder().encode(given);
  const expectedBytes = new TextEncoder().encode(expected);
  let difference = givenBytes.length ^ expectedBytes.length;
  for (let index = 0; index < expectedBytes.length; index += 1) {
    difference |= (givenBytes[index] ?? 0) ^ (expectedBytes[index] ?? 0);
  }
  return difference === 0;
}

/**
 * True once the function has its key, the project's address and the service role key (set by
 * hand at go-live, index.ts); until then every call is refused.
 *
 * @param options - the worker's options
 * @returns true when set up
 */
function isSetUp(options: WorkerOptions): boolean {
  return (options.workerKey ?? '') !== '' && options.serviceRoleKey !== '' && options.supabaseUrl !== '';
}

/**
 * Draws one batch: claims the due cards, deletes the files of withdrawn ones, draws and saves the
 * rest, then asks for the next batch when this one was full (more are likely due). Only one batch
 * runs at a time, so the function never runs several copies against the processor limit.
 *
 * @param options - the worker's options
 * @param brand - the brand
 * @returns the counts of this batch
 */
async function runOneBatch(options: WorkerOptions, brand: CardBrand): Promise<WorkerResult> {
  const batchSize = options.batchSize ?? CARDS_A_CALL;
  // Step 1: the due cards, and the files that have to go, deleted at once.
  const claim = (await callDatabase(options, 'link_card_worker_claim', { batch_size: batchSize })) as {
    due: DueCard[];
    withdrawn: string[];
  };
  await deleteListedFiles(options, claim.withdrawn);
  // Step 2: draw, keep and point.
  const counts = await drawDueCards(options, brand, claim.due);
  // Step 3: a full batch, or cards handed back undrawn, means more may wait, so the next call
  // starts now rather than at the next two-minute run. A failed hand-over only waits for that run.
  const moreMayWait = claim.due.length >= batchSize || counts.released > 0;
  if (moreMayWait && options.callNext !== undefined) {
    await options.callNext().catch(() => console.error('link-cards: the next batch could not be asked for'));
  }
  return { ...counts, withdrawn: claim.withdrawn.length };
}

/**
 * Answers one call from the database (or from the function's own previous batch).
 *
 * @param request - the call, with "Authorization: Bearer <key>"
 * @param options - the worker's options
 * @returns 202 { started } at once when the drawing runs later (runLater), otherwise
 *   { drawn, undrawable, saved, failed, released, withdrawn } as JSON; 405 for anything but POST, 503 while a
 *   key or the brand is not set, 401 for a wrong key, 502 when the database couldn't be reached
 */
export async function handleLinkCards(request: Request, options: WorkerOptions): Promise<Response> {
  // Step 1: only a POST with the right key, once everything is set up.
  if (request.method !== 'POST') return Response.json({ error: 'post_only' }, { status: 405 });
  const brand = options.brand;
  if (!isSetUp(options) || brand === null) return Response.json({ error: 'not_set_up' }, { status: 503 });
  const given = (request.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '');
  if (!isSameKey(given, options.workerKey ?? '')) return Response.json({ error: 'not_allowed' }, { status: 401 });
  // Step 2: on the server, answer at once and draw afterwards.
  if (options.runLater !== undefined) {
    options.runLater(runOneBatch(options, brand).catch(logDatabaseFailure));
    return Response.json({ started: true }, { status: 202 });
  }
  try {
    return Response.json(await runOneBatch(options, brand));
  } catch (error) {
    logDatabaseFailure(error);
    return Response.json({ error: 'database_failed' }, { status: 502 });
  }
}

/**
 * Logs that a batch failed. Only the message goes to the log: never a title, a name or a key.
 *
 * @param error - what was thrown
 */
function logDatabaseFailure(error: unknown): void {
  console.error('link-cards: the database call failed', error instanceof Error ? error.message : 'unknown');
}
