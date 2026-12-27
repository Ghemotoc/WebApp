/**
 * ClassicCredit: the line under a classic's blurb that says where its text came from and under
 * which licence (S1-E11-16; bundle CLASSIC-CREDIT, Robert, 28 Nov 2026, 05:30 and 05:37 UTC:
 * "just the license and the source (hyperlinked)"; moved under the blurb as one meta line in
 * NEWLOOK-5a, board B21: "Source: Project Gutenberg · Licence: Public domain").
 *
 * The source edition and the licence are both links; a classic added before the staff form saved
 * a source says "Source to be added." The translator sits in the hero, beside the author's name.
 * A translation under an open license has a second line: "Translated by Mira Lane · License of the
 * translation: CC BY 4.0 · Layout changed". Such a license asks for the name, the license and what we
 * changed (S1-E5-40; the words are LEGAL's, 27 Dec 2026).
 * Who uses it: StoryPage's StoryColumns, for a classic.
 * What it calls: classicSourceLicence (the licence from the source link's host).
 */
import { useTranslation } from 'react-i18next';

import type { ClassicAuthor } from '../api/storyPage';
import type { OpenLicence } from '../api/editions';
import { classicSourceLicence } from '../lib/classicCredit';
import { useTranslationCreditTranslation } from '../registerTranslationCreditTranslations';

/** Source and licence links open in a new tab and pass nothing on (CLAUDE.md rule 8). */
const LINK_CLASS = 'text-link underline hover:text-link-hover';

/**
 * The licence the source publishes its texts under, as a link where it has one.
 *
 * @returns " · Licence: CC BY-SA 4.0", or nothing for a source not on the list
 */
function LicencePart({ sourceUrl }: { sourceUrl: string | null }) {
  const { t } = useTranslation('reading');
  const licence = classicSourceLicence(sourceUrl);
  if (licence === null) return null;
  const name = t(`classicCredit.licence.${licence.kind}`);
  return (
    <>
      {' · '}
      {t('classicCredit.licenceLabel')}{' '}
      {licence.url === null ? (
        name
      ) : (
        <a href={licence.url} rel="nofollow ugc noopener" target="_blank" className={LINK_CLASS}>
          {name}
        </a>
      )}
    </>
  );
}

/**
 * The credit a translation's open license asks for (S1-E5-40).
 *
 * @param translatorName - the translator; CC0 asks for no credit, so it may be missing
 * @param licence - the translation's license
 * @returns the line
 */
function TranslationCreditLine({
  translatorName,
  licence,
}: {
  translatorName: string | null;
  licence: OpenLicence;
}) {
  const { t } = useTranslation('reading');
  const { t: tCredit } = useTranslationCreditTranslation();
  // CC0 gives up every right, so it doesn't ask what was changed.
  const asksForChanges = !licence.url.includes('/publicdomain/zero/');
  return (
    <p className="m-0 type-meta text-ink-muted">
      {translatorName !== null && (
        <>
          {t('storyPage.classicTranslatedBy', { name: translatorName })}
          {' · '}
        </>
      )}
      {tCredit('licence')}{' '}
      <a href={licence.url} rel="nofollow ugc noopener" target="_blank" className={LINK_CLASS}>
        {licence.name}
      </a>
      {asksForChanges && (
        <>
          {' · '}
          {tCredit('layoutChanged')}
        </>
      )}
    </p>
  );
}

/**
 * The source edition and its licence.
 *
 * @param author - the classic's author and source facts
 * @returns the meta line, or "Source to be added."
 */
function SourceLine({ author }: { author: ClassicAuthor }) {
  const { t } = useTranslation('reading');
  // A classic added before S1-E11-16 has no source yet (AC 5).
  if (author.sourceTitle === null || author.sourceUrl === null) {
    return <p className="m-0 type-meta text-ink-muted">{t('classicCredit.sourceMissing')}</p>;
  }
  return (
    <p className="m-0 type-meta text-ink-muted">
      {t('storyPage.classicSource')}{' '}
      <a href={author.sourceUrl} rel="nofollow ugc noopener" target="_blank" className={LINK_CLASS}>
        {author.sourceTitle}
      </a>
      <LicencePart sourceUrl={author.sourceUrl} />
    </p>
  );
}

/**
 * Renders the credit.
 *
 * @param author - the classic's author and source facts from get_story_page()
 * @returns the source line and, for a translation under an open license, its own credit
 */
export function ClassicCredit({ author }: { author: ClassicAuthor }) {
  const licence = author.translationLicence ?? null;
  return (
    <div className="flex flex-col gap-1">
      <SourceLine author={author} />
      {licence !== null && (
        <TranslationCreditLine translatorName={author.translatorName} licence={licence} />
      )}
    </div>
  );
}
