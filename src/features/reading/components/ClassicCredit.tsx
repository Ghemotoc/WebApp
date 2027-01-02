/**
 * ClassicCredit: the rows that say where a classic's text came from and under which license
 * (S1-E11-16; bundle CLASSIC-CREDIT, Robert, 28 Nov 2026, 05:30 and 05:37 UTC: "just the license
 * and the source (hyperlinked)"; rows of a label and a value since S1-E20-13, board R8-StoryPage).
 *
 * The source edition and the license are both links; a classic added before the staff form saved a
 * source says "Source to be added." A translation under an open license has a row of its own:
 * "License of the translation: CC BY 4.0 · Layout changed". Such a license asks for the translator's
 * name, the license and what we changed (S1-E5-40; the words are LEGAL's, 27 Dec 2026), so the
 * translator gets a row here when EditionFactRows has none.
 * Who uses it: StoryLabels, for a classic.
 * What it calls: classicSourceLicence (the license from the source link's host).
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import type { OpenLicence } from '../api/editions';
import type { ClassicAuthor } from '../api/storyPage';
import { classicSourceLicence } from '../lib/classicCredit';
import { useEditionsTranslation } from '../registerEditionsTranslations';
import { useStoryPageTranslation } from '../registerStoryPageTranslations';
import { useTranslationCreditTranslation } from '../registerTranslationCreditTranslations';

import { FactRow } from './FactRow';

/**
 * A link to the source or a license. It opens in a new tab and passes nothing on (CLAUDE.md rule 8).
 *
 * @returns the link
 */
function CreditLink({ to, children }: { to: string; children: ReactNode }) {
  return (
    <a
      href={to}
      rel="nofollow ugc noopener"
      target="_blank"
      className="text-link underline underline-offset-3 hover:text-link-hover"
    >
      {children}
    </a>
  );
}

/**
 * The source edition, or "Source to be added."
 *
 * @returns the row
 */
function SourceRow({ author }: { author: ClassicAuthor }) {
  const { t } = useTranslation('reading');
  const { t: pageText } = useStoryPageTranslation();
  // A classic added before S1-E11-16 has no source yet (AC 5).
  const isMissing = author.sourceTitle === null || author.sourceUrl === null;
  return (
    <FactRow label={pageText('source')}>
      {isMissing ? (
        t('classicCredit.sourceMissing')
      ) : (
        <CreditLink to={author.sourceUrl ?? ''}>{author.sourceTitle}</CreditLink>
      )}
    </FactRow>
  );
}

/**
 * The license that the source publishes its texts under, as a link where it has one.
 *
 * @returns the row, or nothing for a source that is not on the list
 */
function SourceLicenseRow({ sourceUrl }: { sourceUrl: string | null }) {
  const { t } = useTranslation('reading');
  const { t: pageText } = useStoryPageTranslation();
  const license = classicSourceLicence(sourceUrl);
  if (license === null) return null;
  const name = t(`classicCredit.licence.${license.kind}`);
  return (
    <FactRow label={pageText('license')}>
      {license.url === null ? name : <CreditLink to={license.url}>{name}</CreditLink>}
    </FactRow>
  );
}

/**
 * The license of a translation and what we changed (S1-E5-40).
 *
 * @returns the row
 */
function TranslationLicenseRow({ license }: { license: OpenLicence }) {
  const { t: creditText } = useTranslationCreditTranslation();
  const { t: pageText } = useStoryPageTranslation();
  // CC0 gives up every right, so it doesn't ask what was changed.
  const asksForChanges = !license.url.includes('/publicdomain/zero/');
  return (
    <FactRow label={pageText('translationLicense')}>
      <CreditLink to={license.url}>{license.name}</CreditLink>
      {asksForChanges && ` · ${creditText('layoutChanged')}`}
    </FactRow>
  );
}

/**
 * Renders the rows.
 *
 * @param props.author - the classic's author and source facts from get_story_page()
 * @param props.isTranslatorNamed - true when another row of the box already names the translator
 * @returns the translator, the source, its license and the license of an open translation
 */
export function ClassicCredit({
  author,
  isTranslatorNamed = false,
}: {
  author: ClassicAuthor;
  isTranslatorNamed?: boolean;
}) {
  const { t } = useEditionsTranslation();
  const license = author.translationLicence ?? null;
  return (
    <>
      {author.translatorName !== null && !isTranslatorNamed && (
        <FactRow label={t('about.translator')}>{author.translatorName}</FactRow>
      )}
      <SourceRow author={author} />
      <SourceLicenseRow sourceUrl={author.sourceUrl} />
      {license !== null && <TranslationLicenseRow license={license} />}
    </>
  );
}
