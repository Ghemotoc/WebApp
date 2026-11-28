/**
 * PlayCastBox: the Characters box at the start of a play's chapter, under the byline (bundle
 * LAYOUTS-3; board B16-ReaderPlay: "CHARACTERS", two columns on desktop and tablet, one on phones).
 *
 * A box with the `eyebrow` label and the cast (PlayCastList). It is a section named by its label,
 * so a screen reader can jump to it or past it. Nothing is drawn for a play without a cast.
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
      className="flex flex-col gap-4 rounded-card border border-border bg-surface p-6"
    >
      <h2 id="play-cast-title" className="eyebrow m-0">
        {t('play.characters')}
      </h2>
      <PlayCastList cast={cast} language={language} columns />
    </section>
  );
}
