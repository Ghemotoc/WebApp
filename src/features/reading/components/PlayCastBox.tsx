/**
 * PlayCastBox: the Characters box at the start of a play's chapter, under the byline (bundle
 * LAYOUTS-3; board B16-ReaderPlay, the kit's `.cast`, NEWLOOK-5b: a box of rows, each name in a
 * 160 px column and its note beside it, a line between rows, no visible label).
 *
 * A box with the cast (PlayCastList). It is a section named "Characters" (a heading kept for
 * screen readers), so a screen reader can jump to it or past it. Nothing is drawn for a play
 * without a cast.
 * Who uses it: ChapterReaderHeader, for a chapter whose layout is 'play'.
 */
import { useTranslation } from 'react-i18next';

import type { CastMember } from '@/schemas/playCast';

import { PlayCastList } from './PlayCastList';

/** What the box needs. */
export interface PlayCastBoxProps {
  cast: CastMember[];
  /** The story's language. */
  language: string;
}

/**
 * Renders the box.
 *
 * @param props - the cast and the story's language
 * @returns the section, or null when the cast is empty
 */
export function PlayCastBox({ cast, language }: PlayCastBoxProps) {
  const { t } = useTranslation('reading');
  if (cast.length === 0) return null;
  return (
    <section
      aria-labelledby="play-cast-title"
      data-testid="play-cast"
      className="rounded-card border border-border bg-surface px-5 py-2"
    >
      <h2 id="play-cast-title" className="sr-only">
        {t('play.characters')}
      </h2>
      <PlayCastList cast={cast} language={language} columns />
    </section>
  );
}
