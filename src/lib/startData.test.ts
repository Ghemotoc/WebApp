/**
 * Tests for the answers sent along with the page (SPEED-2): when they stand in for a request to
 * the database, and when they must not.
 */
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { resetStartDataForTests, startAnswerFor, startCountry } from './startData';
import { START_DATA_ELEMENT_ID, startRequestKey } from './startDataFormat';

const shelfAddress = 'https://database.example/rest/v1/rpc/browse_stories';
const placesAddress = 'https://database.example/rest/v1/rpc/website_places';
const flagsAddress = 'https://database.example/rest/v1/feature_flags?select=key%2Cis_enabled';
const shelfBody = JSON.stringify({ page_size: 21, list_kind: 'trending' });

/** Writes the element the server writes, with one answer of each kind. */
function pageBringsAnswers(language = 'en') {
  const element = document.createElement('script');
  element.type = 'application/json';
  element.id = START_DATA_ELEMENT_ID;
  element.textContent = JSON.stringify({
    language,
    country: { country: 'RO', token: 'signed', region: null, regionToken: null, ipToken: null },
    everyone: { [startRequestKey(placesAddress, '{}')]: ['places'] },
    visitors: {
      [startRequestKey(shelfAddress, shelfBody)]: ['stories'],
      [startRequestKey(flagsAddress)]: ['flags'],
    },
  });
  document.head.append(element);
}

/** The options of a function call, as Supabase sends them for a visitor unless told otherwise. */
function call(body: string, headers: Record<string, string> = {}): RequestInit {
  return {
    method: 'POST',
    body,
    headers: { apikey: 'public', Authorization: 'Bearer public', ...headers },
  };
}

beforeEach(() => {
  document.documentElement.lang = 'en';
  resetStartDataForTests();
});

afterEach(() => {
  document.getElementById(START_DATA_ELEMENT_ID)?.remove();
  vi.useRealTimers();
});

describe('the answers sent along with the page', () => {
  it('answer the same question whatever order its parts are written in', async () => {
    pageBringsAnswers();
    const answer = startAnswerFor(
      shelfAddress,
      call(JSON.stringify({ list_kind: 'trending', page_size: 21 })),
    );
    expect(await answer?.json()).toEqual(['stories']);
  });

  it('answer a plain table read', async () => {
    pageBringsAnswers();
    const headers = { apikey: 'public', Authorization: 'Bearer public' };
    expect(await startAnswerFor(flagsAddress, { headers })?.json()).toEqual(['flags']);
  });

  it('never answer another question', () => {
    pageBringsAnswers();
    expect(startAnswerFor(shelfAddress, call('{"list_kind":"completed"}'))).toBeNull();
  });

  it("never give a visitor's answer to a member, only the answers that hold for everyone", () => {
    pageBringsAnswers();
    const member = { Authorization: 'Bearer member-token' };
    expect(startAnswerFor(shelfAddress, call(shelfBody, member))).toBeNull();
    expect(startAnswerFor(placesAddress, call('{}', member))).not.toBeNull();
  });

  it('never answer a visitor who has said they are 18 or over, whose lists are longer', () => {
    pageBringsAnswers();
    const adult = call(shelfBody, { 'X-Visitor-Adult': 'yes' });
    expect(startAnswerFor(shelfAddress, adult)).toBeNull();
  });

  it('never answer in another language than the page is drawn in', () => {
    pageBringsAnswers('ro');
    expect(startAnswerFor(shelfAddress, call(shelfBody))).toBeNull();
  });

  it('never stand in for a delete', () => {
    pageBringsAnswers();
    expect(startAnswerFor(flagsAddress, { method: 'DELETE' })).toBeNull();
  });

  it('are used for ten seconds only, so a later read is always fresh', () => {
    vi.useFakeTimers();
    pageBringsAnswers();
    expect(startAnswerFor(shelfAddress, call(shelfBody))).not.toBeNull();
    vi.advanceTimersByTime(10_001);
    expect(startAnswerFor(shelfAddress, call(shelfBody))).toBeNull();
    expect(startCountry()).toBeNull();
  });

  it('are skipped when the element is missing or damaged', () => {
    expect(startAnswerFor(shelfAddress, call(shelfBody))).toBeNull();
    resetStartDataForTests();
    vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    pageBringsAnswers();
    const element = document.getElementById(START_DATA_ELEMENT_ID);
    if (element !== null) element.textContent = '{';
    expect(startAnswerFor(shelfAddress, call(shelfBody))).toBeNull();
  });

  it("bring the visitor's country and its signed token", () => {
    pageBringsAnswers();
    expect(startCountry()).toEqual({
      country: 'RO',
      token: 'signed',
      region: null,
      regionToken: null,
      ipToken: null,
    });
  });
});
