/**
 * Meaning-based search (SEARCH-2d): turns words into bge-m3 vectors with Cloudflare Workers AI.
 *
 * Two Pages Functions call this file:
 * - functions/api/search.ts (GET /api/search?q=…): the search page asks for the vector of what a
 *   reader typed, then passes it to browse_stories() as query_meaning. The words are sent to
 *   Workers AI and nowhere else: never logged, never stored, never cached (CLAUDE.md rule 12).
 * - functions/api/embed-stories.ts (POST /api/embed-stories): the database's run_meaning_worker()
 *   calls it every 10 minutes with the worker key; it claims stale stories
 *   (meaning_worker_claim()), makes their vectors and saves them (meaning_worker_save()).
 *
 * The AI binding is set by hand on the Pages project (Settings → Bindings → Workers AI, name AI).
 * Without it both answers say "not set up" and the search page keeps to words alone, so nothing
 * breaks while it is missing. Nothing here runs unless the semantic_search switch is on: the
 * front end asks /api/search only then, and the database calls /api/embed-stories only then.
 */

/** The embedding model: multilingual (100+ languages), 1024 numbers a vector. */
export const meaningModel = '@cf/baai/bge-m3';

/** How many numbers a bge-m3 vector has; the database column is halfvec(1024). */
export const meaningSize = 1024;

/** The longest query sent to the model; the search box allows no more. */
export const longestQuery = 200;

/** How long the search page's vector may take before the page searches by words alone. */
export const queryTimeoutMs = 300;

/** The part of Cloudflare's Workers AI binding this file uses. */
export interface MeaningAi {
  run(model: string, input: { text: string[] }): Promise<{ data?: number[][] }>;
}

/**
 * Asks Workers AI for the vectors of some texts.
 *
 * @param ai - the Workers AI binding
 * @param texts - the texts, in order
 * @returns one vector a text, in the same order
 * Errors: throws when the model fails or answers vectors of the wrong size or count.
 */
export async function vectorsOf(ai: MeaningAi, texts: string[]): Promise<number[][]> {
  const answer = await ai.run(meaningModel, { text: texts });
  const vectors = answer.data ?? [];
  // A wrong count or size would save the wrong story's meaning, so refuse it whole.
  const isWellFormed =
    vectors.length === texts.length && vectors.every((vector) => vector.length === meaningSize);
  if (!isWellFormed) throw new Error('Unexpected vectors from the model.');
  return vectors;
}

/**
 * Waits for a promise, or gives up after some milliseconds.
 *
 * @param work - the promise
 * @param milliseconds - how long to wait
 * @returns the result, or null when it took too long
 */
async function withinTime<Result>(work: Promise<Result>, milliseconds: number) {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const tooLate = new Promise<null>((resolve) => {
    timer = setTimeout(() => resolve(null), milliseconds);
  });
  try {
    return await Promise.race([work, tooLate]);
  } finally {
    clearTimeout(timer);
  }
}

/** A JSON answer that no browser or proxy keeps: the query is the reader's own. */
function privateJson(body: unknown, status: number): Response {
  return Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
}

/**
 * Answers GET /api/search?q=…: the vector of what a reader typed.
 *
 * @param request - the search page's call
 * @param ai - the Workers AI binding, or undefined when it isn't set up
 * @returns 200 { meaning: number[] }; 204 when there is no binding, the model is slow or fails
 *   (the page then searches by words alone); 400 for an empty or too long query; 405 for
 *   anything but GET
 * Errors: none thrown; nothing is logged (CLAUDE.md rule 12).
 */
export async function handleMeaningQuery(
  request: Request,
  ai: MeaningAi | undefined,
): Promise<Response> {
  if (request.method !== 'GET') return privateJson({ error: 'get_only' }, 405);
  // Step 1: the words, trimmed; the search box sends at most 200 characters.
  const query = (new URL(request.url).searchParams.get('q') ?? '').trim();
  if (query === '' || query.length > longestQuery) return privateJson({ error: 'bad_query' }, 400);
  // Step 2: no binding means meaning search isn't set up here (locally, previews).
  if (ai === undefined) return new Response(null, { status: 204 });
  // Step 3: the vector, or nothing when the model is slow or fails.
  const vectors = await withinTime(
    vectorsOf(ai, [query]).catch(() => null),
    queryTimeoutMs,
  );
  if (vectors === null) return new Response(null, { status: 204 });
  return privateJson({ meaning: vectors[0] }, 200);
}

/** One story the worker claimed: the text to turn into a vector, and its version. */
export interface ClaimedMeaning {
  story_id: string;
  text: string;
  version: string;
}

/** What the embed worker needs: the database, the key and the model. */
export interface EmbedStoriesOptions {
  supabaseUrl: string;
  anonKey: string;
  workerKey: string | undefined;
  ai: MeaningAi | undefined;
}

/**
 * Calls one of the worker's database functions with the public key; the worker key is checked
 * inside the function.
 *
 * @returns the response, or null when the database couldn't be reached
 */
async function callDatabase(
  name: string,
  body: Record<string, unknown>,
  options: EmbedStoriesOptions,
): Promise<Response | null> {
  return fetch(`${options.supabaseUrl}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: options.anonKey,
      Authorization: `Bearer ${options.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  }).catch(() => null);
}

/**
 * Why the embed worker refuses a call, if it does: a wrong method, a missing key or binding, or a
 * wrong key.
 *
 * @param request - the call
 * @param options - the key and the binding
 * @returns the refusal to answer, or null when the call may go on
 */
function refusalOf(request: Request, options: EmbedStoriesOptions): Response | null {
  if (request.method !== 'POST') return privateJson({ error: 'post_only' }, 405);
  const workerKey = options.workerKey ?? '';
  if (workerKey === '' || options.ai === undefined) {
    return privateJson({ error: 'not_set_up' }, 503);
  }
  const given = (request.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '');
  if (given !== workerKey) return privateJson({ error: 'not_allowed' }, 401);
  return null;
}

/**
 * Answers POST /api/embed-stories, the database's own call every 10 minutes.
 *
 * @param request - the call from run_meaning_worker(), with "Authorization: Bearer <worker key>"
 * @param options - the database, the key and the model
 * @returns 200 { saved }; 401 for a wrong key; 405 for anything but POST; 503 when the key or the
 *   binding isn't set, or the database or model can't be reached (the vectors stay stale and the
 *   next run tries again)
 * Errors: none thrown; nothing is logged (CLAUDE.md rule 12).
 */
export async function handleEmbedStories(
  request: Request,
  options: EmbedStoriesOptions,
): Promise<Response> {
  // Step 1: only the database's own call, with the worker key.
  const refusal = refusalOf(request, options);
  if (refusal !== null) return refusal;
  const workerKey = options.workerKey ?? '';
  const ai = options.ai as MeaningAi;
  // Step 2: the stale stories, oldest change first.
  const claim = await callDatabase(
    'meaning_worker_claim',
    { worker_key: workerKey, batch_size: 20 },
    options,
  );
  if (claim === null || !claim.ok) return privateJson({ error: 'unavailable' }, 503);
  const claimed = (await claim.json()) as ClaimedMeaning[];
  if (claimed.length === 0) return privateJson({ saved: 0 }, 200);
  // Step 3: one call to the model for the whole batch.
  const vectors = await vectorsOf(
    ai,
    claimed.map((story) => story.text),
  ).catch(() => null);
  if (vectors === null) return privateJson({ error: 'unavailable' }, 503);
  // Step 4: save; the database skips a story whose text changed since the claim.
  const items = claimed.map((story, index) => ({
    story_id: story.story_id,
    version: story.version,
    meaning: vectors[index],
  }));
  const saved = await callDatabase(
    'meaning_worker_save',
    { worker_key: workerKey, items },
    options,
  );
  if (saved === null || !saved.ok) return privateJson({ error: 'unavailable' }, 503);
  return privateJson({ saved: (await saved.json()) as number }, 200);
}
