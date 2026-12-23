/**
 * The facts line on the new story preview (NEWLOOK-7a, boards D02 and D17): "Fiction · Mystery ·
 * English", and for a book of poems "Poetry · English · 0 poems".
 *
 * Order: the category, the genres picked (one fact, joined with commas; poetry has none), the
 * language, the poem count for poetry, then the rating when it limits who can read (Young
 * Adult, Adult). Before a category is picked the line says only where these will show ("Category and
 * rating show here", board D16).
 * Who uses it: NewStoryPreview. It calls nothing but the names it is given; it is pure.
 */
import type { TFunction } from 'i18next';

import type { MetaFact } from '@/components/ui/MetaLine';
import { languageMenuName } from '@/lib/language-names';
import { isForEveryone } from '@/schemas/story';

import type { Genre } from '../api/genres';
import type { StoryAnswers } from '../hooks/storyAnswers';
import { chosenGenreNames } from './genreChoices';

/**
 * The facts for the preview's meta line.
 *
 * @param answers - what the writer has filled in so far
 * @param genres - the genre list, to name the picked genres
 * @param t - the writing namespace's translate function
 * @param interfaceLanguage - the interface language, to name the story's language and genres in
 * @returns the facts, in reading order
 */
export function newStoryPreviewFacts(
  answers: StoryAnswers,
  genres: readonly Genre[],
  t: TFunction<'writing'>,
  interfaceLanguage: string,
): MetaFact[] {
  // Step 1: nothing picked yet, so the line says what will show here.
  if (answers.categorySlug === '') return [{ text: t('newStory.preview.noFacts') }];
  const isPoetry = answers.categorySlug === 'poetry';
  // Step 2: the category, then the genres (a book of poems has none, board D17).
  const facts: MetaFact[] = [{ text: t(`categories.${answers.categorySlug}`) }];
  const genreNames = isPoetry
    ? []
    : chosenGenreNames(answers.genreSlugs, genres, interfaceLanguage);
  if (genreNames.length > 0) facts.push({ text: genreNames.join(', ') });
  // Step 3: the language, named in the interface language (S1-E3-01: any language of the world).
  facts.push({ text: languageMenuName(answers.languageCode, interfaceLanguage) });
  // Step 4: a new book of poems holds no poem yet (board D17 "0 poems").
  if (isPoetry) facts.push({ text: t('newStory.preview.poems', { count: 0 }) });
  // Step 5: the rating, only when it limits who can read (CLAUDE.md rule 18).
  if (answers.rating !== null && !isForEveryone(answers.rating)) {
    facts.push({ text: t(`rating.${answers.rating}`) });
  }
  return facts;
}
