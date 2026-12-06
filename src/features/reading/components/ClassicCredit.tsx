/**
 * ClassicCredit: the line under a classic's blurb that says where its text came from and under
 * which licence (S1-E11-16; bundle CLASSIC-CREDIT, Robert, 28 Nov 2026, 05:30 and 05:37 UTC:
 * "just the license and the source (hyperlinked)"; moved under the blurb as one meta line in
 * NEWLOOK-5a, board B21: "Source: Project Gutenberg · Licence: Public domain").
 *
 * The source edition and the licence are both links; a classic added before the staff form saved
 * a source says "Source to be added." The translator sits in the hero, beside the author's name.
 * Who uses it: StoryPage's StoryColumns, for a classic.
 * What it calls: classicSourceLicence (the licence from the source link's host).
 */
import { useTranslation } from 'react-i18next';

import type { ClassicAuthor } from '../api/storyPage';
import { classicSourceLicence } from '../lib/classicCredit';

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
 * Renders the credit line.
 *
 * @param author - the classic's author and source facts from get_story_page()
 * @returns the meta line
 */
export function ClassicCredit({ author }: { author: ClassicAuthor }) {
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
