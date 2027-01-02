/**
 * AlsoInLine: "Also in Français, Română and Ελληνικά, the original": one line under the blurb with
 * a link to each other language of the story (TRANSLATE-1b; one line of links since S1-E20-13,
 * board R8-StoryPage; approved by Robert, 31 Dec 2026).
 *
 * Robert's rule (16 Nov 2026, 12:23 UTC): a story in one language shows nothing about languages.
 * The original comes last, so "the original" can't be read as part of the next name.
 * Who uses it: StoryHero. What it calls: Intl.ListFormat for the commas and the "and" of the
 * interface language, and useRememberLanguage, so the story opens in the picked language next time.
 */
import { Fragment } from 'react';
import { Link } from 'react-router';

import { languageOwnName } from '@/lib/language-names';
import { languageAttributes } from '@/lib/text-direction';

import type { StoryEdition } from '../api/editions';
import { useRememberLanguage } from '../hooks/useRememberLanguage';
import { useEditionsTranslation } from '../registerEditionsTranslations';

/**
 * Renders the line.
 *
 * @param props.editions - the story's editions, the one on screen included
 * @returns the line, or nothing for a story in one language
 */
export function AlsoInLine({ editions }: { editions: StoryEdition[] }) {
  const { t, i18n } = useEditionsTranslation();
  const remember = useRememberLanguage(editions);
  // Step 1: the other languages, the original last.
  const others = editions
    .filter((edition) => !edition.isCurrent)
    .sort((first, second) => Number(first.isOriginal) - Number(second.isOriginal));
  if (others.length === 0) return null;
  // Step 2: the list in parts, so each name can be a link and the words between them stay words.
  const parts = new Intl.ListFormat(i18n.language, { type: 'conjunction' }).formatToParts(
    others.map((edition) => edition.slug),
  );
  return (
    <p className="m-0 type-meta text-ink-muted">
      {t('about.alsoIn')}{' '}
      {parts.map((part, index) => {
        const edition =
          part.type === 'element' ? others.find(({ slug }) => slug === part.value) : undefined;
        if (edition === undefined) return <Fragment key={index}>{part.value}</Fragment>;
        const name = languageOwnName(edition.languageCode);
        return (
          <Link
            key={edition.slug}
            to={`/s/${edition.slug}`}
            onClick={() => remember(edition.languageCode)}
            {...(edition.isOriginal ? {} : languageAttributes(edition.languageCode))}
            className="hit-target font-semibold text-link underline underline-offset-3"
          >
            {edition.isOriginal ? t('theOriginal', { language: name }) : name}
          </Link>
        );
      })}
    </p>
  );
}
