/**
 * The facts line on the new story preview (NEWLOOK-7a, boards D16, D02 and D17), checked with the
 * real English locale file.
 */
import i18next, { type TFunction } from 'i18next';
import { beforeAll, describe, expect, it } from 'vitest';

import enWriting from '@/locales/en/writing.json';

import type { Genre } from '../api/genres';
import { emptyAnswers } from '../hooks/useNewStoryForm';

import { newStoryPreviewFacts } from './newStoryPreviewFacts';

let english: TFunction<'writing'>;

beforeAll(async () => {
  const instance = i18next.createInstance();
  await instance.init({
    lng: 'en',
    resources: { en: { writing: enWriting } },
    defaultNS: 'writing',
  });
  english = instance.getFixedT('en', 'writing');
});

/** One genre as the genre list holds it. */
const mystery: Genre = {
  slug: 'mystery',
  groupKey: 'fiction',
  names: { en: 'Mystery', ro: 'Mister' },
  minimumRating: 'all_ages',
};

/** The facts' words only. */
function wordsOf(answers: Parameters<typeof newStoryPreviewFacts>[0]): string[] {
  return newStoryPreviewFacts(answers, [mystery], english, 'en').map((fact) => fact.text);
}

describe('newStoryPreviewFacts', () => {
  it('says where the facts will show while no category is picked (board D16)', () => {
    expect(wordsOf(emptyAnswers('en'))).toEqual(['Category and rating show here']);
  });

  it('reads "Fiction · Mystery · English" for a story with a genre (board D02)', () => {
    const answers = { ...emptyAnswers('en'), categorySlug: 'fiction', genreSlugs: ['mystery'] };
    expect(wordsOf(answers)).toEqual(['Fiction', 'Mystery', 'English']);
  });

  it('reads "Poetry · English · 0 poems" for a book of poems and leaves its genres out (board D17)', () => {
    const answers = { ...emptyAnswers('en'), categorySlug: 'poetry', genreSlugs: ['mystery'] };
    expect(wordsOf(answers)).toEqual(['Poetry', 'English', '0 poems']);
  });

  it('adds the rating only when it limits who can read', () => {
    const allAges = { ...emptyAnswers('en'), categorySlug: 'plays', rating: 'all_ages' as const };
    expect(wordsOf(allAges)).toEqual(['Plays', 'English']);
    expect(wordsOf({ ...allAges, rating: '16_plus' as const })).toHaveLength(3);
  });
});
