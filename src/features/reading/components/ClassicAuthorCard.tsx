/**
 * ClassicAuthorCard: a classic's author box at the top of the story page's right column (story
 * ANTHEM-FLAGS-1; DESIGN, 16 Dec 2026, 20:37 UTC, boards B09, B21 and B24, kit `authorCard`).
 *
 * Lighter than a member's writer box, because a classic's author has no account: the name, "Died
 * 1889" (left out for a living or unknown author, LIVING-1) and "12 classics" as a link to the
 * author's page (S1-E5-17), or to the search for the author's name when there is none. No bio, no
 * face, no Follow. "The author" stays as a heading for screen readers.
 * Who uses it: StorySideColumn. What it calls: nothing; story_classic_author() sends the count.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { authorPagePath } from '@/features/authors/lib/authorAddress';
import { classicAuthorName } from '@/lib/classicAuthorName';

import type { ClassicAuthor } from '../api/storyPage';

/**
 * Renders the box.
 *
 * @param props.author - the classic's real author, as get_story_page() sent it
 * @returns the author box
 */
export function ClassicAuthorCard({ author }: { author: ClassicAuthor }) {
  const { t } = useTranslation('reading');
  // The library count links to the author's page (S1-E5-17). Without one, it links to every story
  // the search finds under the author's name, as the database writes it: a description that is
  // translated on screen (S1-E18-29) finds nothing.
  const worksAddress =
    author.pageSlug == null
      ? `/search/stories?q=${encodeURIComponent(author.name)}`
      : authorPagePath(author.pageSlug);
  const count = author.classicsCount ?? null;

  return (
    <section
      aria-labelledby="classic-author-heading"
      className="flex min-w-0 flex-col gap-3 rounded-card bg-surface p-6 wrap-anywhere"
    >
      <h2 id="classic-author-heading" className="sr-only">
        {t('storyPage.authorHeading')}
      </h2>
      <div className="flex min-w-0 flex-col">
        <p className="m-0 font-heading type-subheading break-words text-ink-heading">
          {classicAuthorName(author.name)}
        </p>
        {author.diedYear !== null && (
          <p className="m-0 type-meta text-ink-muted">
            {t('storyPage.authorDied', { year: author.diedYear })}
          </p>
        )}
      </div>
      {count !== null && count > 0 && (
        <Link
          to={worksAddress}
          className="hit-target self-start font-semibold text-link underline underline-offset-[3px]"
        >
          {t('storyPage.authorClassics', { count })}
        </Link>
      )}
    </section>
  );
}
