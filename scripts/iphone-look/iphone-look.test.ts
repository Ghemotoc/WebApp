/**
 * Tests the parts behind the pictures of the iPhone app (S1-E16-85).
 * Who calls it: `npm test`. It asks the live site nothing: every answer here is made up.
 */
import { describe, expect, it } from 'vitest';
import { AppAnswers, type Json, type SavedAnswers } from './answers.ts';
import { databaseIn, scriptsOf } from './live-site.ts';
import { namedFiles } from './name-pictures.ts';
import { pickDevices } from './pick-simulators.ts';

const classic = { slug: 'old-book', writer: { classic_author: { name: 'An old author' } } };
const ofAMember = { slug: 'new-story', writer: { classic_author: null } };

/** The answers over a made-up live site, which also tells what it was asked. */
function answersOver(saved: SavedAnswers = {}) {
  const asked: string[] = [];
  const answers = new AppAnswers(saved, (question, input) => {
    asked.push(question);
    if (question === 'browse_stories')
      return Promise.resolve({ total: 2, stories: [classic, ofAMember] });
    const { story_slug: slug } = input as { story_slug: string };
    if (question === 'get_story_page')
      return Promise.resolve(slug === classic.slug ? classic : ofAMember);
    return Promise.resolve({ body: 'the words' });
  });
  return { answers, asked };
}

describe('what the app may read', () => {
  it.each(['classics', 'search'])('a live list of %s holds classics only', async (kind) => {
    const answer = await answersOver().answers.call('browse_stories', { list_kind: kind });
    expect(answer).toEqual({ found: true, value: { total: 2, stories: [classic] } });
  });

  it('every other list comes from the saved answers', async () => {
    const { answers, asked } = answersOver({
      'browse_stories {"list_kind":"trending"}': { stories: [] },
    });
    const answer = await answers.call('browse_stories', { list_kind: 'trending' });
    expect(answer).toEqual({ found: true, value: { stories: [] } });
    expect(asked).toEqual([]);
  });

  it('a chapter of a classic comes from the live site', async () => {
    const answer = await answersOver().answers.call('get_chapter', { story_slug: classic.slug });
    expect(answer).toEqual({ found: true, value: { body: 'the words' } });
  });

  it.each(['get_story_page', 'get_chapter', 'get_public_story_plan'])(
    '%s of a story by a member stays empty',
    async (question) => {
      const answer = await answersOver().answers.call(question, { story_slug: ofAMember.slug });
      expect(answer).toEqual({ found: true, value: null });
    },
  );

  it('comments never come from the live site', async () => {
    const { answers, asked } = answersOver();
    const answer = await answers.call('chapter_comments', { story_slug: classic.slug });
    expect(answer).toMatchObject({ found: true, value: { total: 0, comments: [] } });
    expect(asked).toEqual([]);
  });

  it('finds a saved answer in whatever order the input stands', async () => {
    const { answers } = answersOver({ 'forum_index {"a":1,"b":2}': 'the forums' });
    expect(await answers.call('forum_index', { b: 2, a: 1 } as Json)).toEqual({
      found: true,
      value: 'the forums',
    });
  });

  it('never shows another story, and tells which question had no answer', async () => {
    const { answers } = answersOver({ 'story_missing_parts {"story_slug":"one"}': 'of one' });
    expect(await answers.call('story_missing_parts', { story_slug: 'two' })).toEqual({
      found: false,
    });
    expect(answers.table('unknown?id')).toEqual({ found: false });
    expect([...answers.missing]).toEqual(['story_missing_parts', 'unknown?id']);
  });
});

it("finds the database in the website's scripts", () => {
  expect(
    scriptsOf('<script src="/assets/index-a1_B.js"></script><link href="/assets/index-a1_B.js">'),
  ).toEqual(['/assets/index-a1_B.js']);
  const address = `https://${'a'.repeat(20)}.supabase.co`;
  expect(databaseIn(`x("${address}","sb_publishable_made-up")`)).toEqual({
    address,
    publicKey: 'sb_publishable_made-up',
  });
  expect(databaseIn(`x("${address}")`)).toBeNull();
});

it('picks a small iPhone, the newest large one and an iPad on the newest system', () => {
  const names = [
    'iPhone 9 Pro Max',
    'iPhone 17 Pro Max',
    'iPhone 17e',
    'iPad mini',
    'iPad Pro 13-inch (M5)',
  ];
  const supportedDeviceTypes = names.map((name) => ({ name, identifier: name }));
  const runtime = (version: string) => ({
    identifier: `com.apple.CoreSimulator.SimRuntime.iOS-${version}`,
    version,
    isAvailable: true,
    supportedDeviceTypes,
  });
  const picked = pickDevices([runtime('26.10'), runtime('26.2')]);
  expect(picked.map((device) => device.deviceType)).toEqual([
    'iPhone 17e',
    'iPhone 17 Pro Max',
    'iPad Pro 13-inch (M5)',
  ]);
  expect(picked[0]?.runtime).toContain('26.10');
  expect(() => pickDevices([])).toThrow('no iOS simulator');
});

it('names our pictures, keeps the film of a failed step and leaves notes out', () => {
  const code = '1B9A6C1E-0000-4000-8000-000000000001';
  const files = namedFiles([
    {
      testIdentifier: 'VisitorLook/testClassics()',
      attachments: [
        { exportedFileName: 'a.png', suggestedHumanReadableName: `classics_day_0_${code}.png` },
        { exportedFileName: 'b.mp4', suggestedHumanReadableName: `Screen Recording_0_${code}.mp4` },
        {
          exportedFileName: 'c.txt',
          suggestedHumanReadableName: `Debug description_0_${code}.txt`,
        },
      ],
    },
  ]);
  expect(files).toEqual([
    { from: 'a.png', to: 'classics_day.png' },
    { from: 'b.mp4', to: 'failed_testClassics_1.mp4' },
  ]);
});
