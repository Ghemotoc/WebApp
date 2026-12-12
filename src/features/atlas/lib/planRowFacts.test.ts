/**
 * Tests for planRowFacts.ts: what a plan card on /plan says under its title (board E20; user
 * stories bundle 6, story 6.1; plan cards since NEWLOOK-8a).
 */
import { describe, expect, it } from 'vitest';

import type { StoryPlanSummary } from '../api/storyPlanList';

import { planCardFacts, planPublishedFact, planWordsFact } from './planRowFacts';

const now = new Date('2026-11-25T12:00:00Z');

/** A drafting plan last edited two days before `now`, with nothing published. */
function plan(changes: Partial<StoryPlanSummary> = {}): StoryPlanSummary {
  return {
    slug: 'salt-mine-choir',
    logline: '',
    writingStatus: 'drafting',
    wordTarget: 40000,
    targetUnit: 'words',
    wordsWritten: 31640,
    linesWritten: 0,
    chapterCount: 12,
    publishedChapters: 0,
    editedAt: '2026-11-23T12:00:00Z',
    ...changes,
  };
}

describe('planWordsFact', () => {
  it('shows the words against the target while the story is being written', () => {
    expect(planWordsFact(plan())).toEqual({
      kind: 'ofTarget',
      written: 31640,
      target: 40000,
      unit: 'words',
    });
  });

  it('shows the words alone once the story is finished', () => {
    expect(planWordsFact(plan({ writingStatus: 'finished' }))).toEqual({
      kind: 'wordsOnly',
      written: 31640,
      unit: 'words',
    });
  });

  it('counts poems or lines when the target does (board E38)', () => {
    const poems = plan({ targetUnit: 'poems', wordTarget: 30, chapterCount: 8 });
    expect(planWordsFact(poems)).toEqual({
      kind: 'ofTarget',
      written: 8,
      target: 30,
      unit: 'poems',
    });
    const lines = plan({ targetUnit: 'lines', wordTarget: 600, linesWritten: 154 });
    expect(planWordsFact(lines)).toMatchObject({ written: 154, unit: 'lines' });
  });

  it('shows the words alone when there is no target', () => {
    expect(planWordsFact(plan({ wordTarget: 0 })).kind).toBe('wordsOnly');
  });
});

describe('planPublishedFact', () => {
  it('counts poems for poetry, essays for essays and chapters otherwise', () => {
    expect(planPublishedFact(plan({ publishedChapters: 6 }), 'fiction')).toEqual({
      kind: 'chaptersOut',
      count: 6,
    });
    expect(planPublishedFact(plan({ publishedChapters: 5 }), 'poetry').kind).toBe('poemsOut');
    expect(planPublishedFact(plan({ publishedChapters: 3 }), 'nonfiction_essays').kind).toBe(
      'essaysOut',
    );
  });

  it('says a story with nothing out is not published', () => {
    expect(planPublishedFact(plan(), 'fiction')).toEqual({ kind: 'notPublished' });
  });
});

describe('planCardFacts', () => {
  it('fills the meter with the share of the target written', () => {
    expect(planCardFacts(plan(), 'fiction', now).percent).toBe(79);
  });

  it('never fills the meter past the target', () => {
    expect(planCardFacts(plan({ wordsWritten: 50000 }), 'fiction', now).percent).toBe(100);
  });

  it('draws no meter once the story is finished or has no target', () => {
    expect(planCardFacts(plan({ writingStatus: 'finished' }), 'fiction', now).percent).toBeNull();
    expect(planCardFacts(plan({ wordTarget: 0 }), 'fiction', now).percent).toBeNull();
  });

  it('lets an edit in the last day stand in for the published parts of a plan in progress', () => {
    const editedAt = '2026-11-25T11:50:00Z';
    const facts = planCardFacts(plan({ editedAt, publishedChapters: 6 }), 'fiction', now);
    expect(facts.published).toBeNull();
    expect(facts.editedAt).toBe(editedAt);
  });

  it('shows the published parts and the edit of an older plan in progress', () => {
    const facts = planCardFacts(plan({ publishedChapters: 6 }), 'fiction', now);
    expect(facts.published).toEqual({ kind: 'chaptersOut', count: 6 });
    expect(facts.editedAt).toBe('2026-11-23T12:00:00Z');
  });

  it('leaves the edit off a finished or paused plan, even one touched today', () => {
    const editedAt = '2026-11-25T11:50:00Z';
    for (const writingStatus of ['finished', 'on_hold'] as const) {
      const facts = planCardFacts(
        plan({ writingStatus, editedAt, publishedChapters: 4 }),
        'fiction',
        now,
      );
      expect(facts.editedAt).toBeNull();
      expect(facts.published).toEqual({ kind: 'chaptersOut', count: 4 });
    }
  });
});
