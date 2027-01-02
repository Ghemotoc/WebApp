/**
 * Stands in for the database while GitHub takes pictures of the iPhone app (S1-E16-85).
 *
 * Who calls it: .github/workflows/iphone-look.yml, as `node scripts/iphone-look/server.ts`.
 * It listens on the same machine only, over plain http, and needs no certificate.
 * What it calls next: answers.ts, which decides what the app may read, and live-site.ts for classics.
 *
 * It writes no address, key or word of a page to the log. It prints the names of questions that
 * nobody saved an answer to, because their part of a page is missing on the pictures.
 */
import { readFileSync } from 'node:fs';
import { createServer, type IncomingMessage } from 'node:http';
import { join } from 'node:path';
import { AppAnswers, type Answer, type Json, type SavedAnswers } from './answers.ts';
import { askerOf, findPublicDatabase } from './live-site.ts';

/** The port the app is built for (iphone-look.yml). */
const port = 8080;

/** Where the saved answers of the Android picture test are. */
const answersFolder = 'apps/kotlin/androidApp/src/test/pictures/answers';

/** One saved file, or only its questions that [wanted] keeps. */
function savedFile(name: string, wanted: (question: string) => boolean = () => true): SavedAnswers {
  const file = JSON.parse(
    readFileSync(join(answersFolder, `${name}.json`), 'utf8'),
  ) as SavedAnswers;
  return Object.fromEntries(Object.entries(file).filter(([question]) => wanted(question)));
}

/** What a visitor reads, with a story's shared world. */
function savedAnswers(): SavedAnswers {
  return {
    ...savedFile('visitor'),
    ...savedFile('atlas-pages', (question) => question.startsWith('get_public_story_plan ')),
  };
}

/** What the app sent, or an empty input. */
async function inputOf(request: IncomingMessage): Promise<Json> {
  const parts: Buffer[] = [];
  for await (const part of request) parts.push(part as Buffer);
  const text = Buffer.concat(parts).toString('utf8');
  return text === '' ? {} : (JSON.parse(text) as Json);
}

/** The answer to one request of the app. */
async function answerTo(request: IncomingMessage, answers: AppAnswers): Promise<Answer> {
  const address = new URL(request.url ?? '/', `http://127.0.0.1:${String(port)}`);
  const [, name] = /^\/rest\/v1\/rpc\/(\w+)$/.exec(address.pathname) ?? [];
  if (name) return answers.call(name, await inputOf(request));
  const [, table] = /^\/rest\/v1\/(\w+)$/.exec(address.pathname) ?? [];
  // A visitor only reads, so nothing but reading gets an answer here.
  if (table && request.method === 'GET') {
    return answers.table(`${table}?${address.searchParams.get('select') ?? '*'}`);
  }
  return { found: false };
}

/** Starts the server and keeps it running until the job ends. */
async function start(): Promise<void> {
  // Step 1: the live site's public key. GitHub hides it in the log from this line on.
  const database = await findPublicDatabase();
  console.log(`::add-mask::${database.publicKey}`);
  const answers = new AppAnswers(savedAnswers(), askerOf(database));
  const named = new Set<string>();

  // Step 2: answer the app. A problem names the question only, never what was asked.
  const server = createServer((request, response) => {
    const send = (status: number, value: Json) => {
      response.writeHead(status, { 'content-type': 'application/json' });
      response.end(JSON.stringify(value));
    };
    answerTo(request, answers).then(
      (answer) => {
        if (answer.found) send(200, answer.value);
        else send(404, { message: 'No saved answer' });
        for (const question of answers.missing) {
          if (!named.has(question)) console.log(`No saved answer: ${question}`);
          named.add(question);
        }
      },
      (problem: unknown) => {
        console.log(`Problem: ${problem instanceof Error ? problem.message : 'unknown'}`);
        send(503, { message: 'No answer' });
      },
    );
  });
  server.listen(port, '127.0.0.1', () => {
    console.log('Ready');
  });
}

await start();
