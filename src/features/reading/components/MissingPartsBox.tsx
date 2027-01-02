/**
 * MissingPartsBox: "Why some are missing", the side box of a classic collection we only partly
 * have (board B21-ClassicMissing; Robert, 1 Dec 2026, approved 3 Dec 2026; moved to the side
 * column as a `.wbox` in NEWLOOK-5a).
 *
 * The box fill, 16 px round, 24 px inside: the heading, "This edition has 43 of the 495 parts.
 * The others have no free edition in the library yet." and a small quiet "Suggest a free
 * edition" that opens Contact us. It draws nothing for a story with no missing parts.
 * Who uses it: StorySideColumn. What it calls: useMissingParts (the same cached read the
 * contents list uses, so it costs no second request).
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';

import type { StoryPageData } from '../api/storyPage';
import { useMissingParts } from '../hooks/useMissingParts';

/**
 * Renders the box, or nothing when every part is in the library.
 *
 * @param props.story - the story the page shows
 * @returns the box or null
 */
export function MissingPartsBox({ story }: { story: StoryPageData }) {
  const { t } = useTranslation('reading');
  const missing = useMissingParts(story.slug, story.writer.classicAuthor !== null);
  // Step 1: only a classic with missing parts has the box; the owner sees the plain list.
  if (missing.length === 0 || story.isOwner) return null;
  // Step 2: the parts in the library are the published ones, as in the contents list.
  const have = story.chapters.filter((chapter) => chapter.status === 'published').length;
  const count = have + missing.length;
  return (
    <section
      aria-labelledby="why-missing-heading"
      className="flex flex-col gap-3 rounded-card border border-border bg-surface p-6"
    >
      <h2 id="why-missing-heading" className="m-0 type-subheading text-ink-heading">
        {t('missingParts.whyHeading')}
      </h2>
      <p className="m-0 type-body text-ink">{t('missingParts.whyText', { have, count })}</p>
      <div>
        <Link to="/contact" className={buttonClassName({ variant: 'secondary', size: 'sm' })}>
          {t('missingParts.tellUs')}
        </Link>
      </div>
    </section>
  );
}
