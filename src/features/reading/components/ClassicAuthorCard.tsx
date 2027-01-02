/**
 * ClassicAuthorCard: a classic's author box at the top of the story page's right column (story
 * ANTHEM-FLAGS-1; DESIGN, 16 Dec 2026, 20:37 UTC, boards B09, B21 and B24, kit `authorCard`).
 *
 * Lighter than a member's writer box, because a classic's author has no account: the initials, the
 * name, "Died 1889 · 12 classics" (no year for a living or unknown author, LIVING-1) and "Open the
 * writer's page" (S1-E5-17; S1-E20-13, board R8-StoryPage). An author without a page has the
 * count as a link to the search for the name. No bio, no Follow. "The author" stays as a
 * heading for screen readers.
 * Who uses it: StorySideColumn. What it calls: PersonAvatar; story_classic_author() sends the count.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { authorPagePath } from '@/features/authors/lib/authorAddress';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { classicAuthorName } from '@/lib/classicAuthorName';
import { historicalYear } from '@/lib/historicalYear';

import type { ClassicAuthor } from '../api/storyPage';
import { useStoryPageTranslation } from '../registerStoryPageTranslations';

/**
 * "Died 1889 · 12 classics", each once it is known.
 *
 * @returns the line, or nothing when neither is known
 */
function AuthorFacts({ author }: { author: ClassicAuthor }) {
  const { t } = useTranslation('reading');
  const facts: MetaFact[] = [];
  if (author.diedYear !== null) {
    // BC-YEARS: an author from before Christ "Died 428 BC".
    facts.push({
      text: t('storyPage.authorDied', { year: historicalYear(author.diedYear, t) }),
    });
  }
  const count = author.classicsCount ?? 0;
  if (count > 0) {
    facts.push({
      text: t('storyPage.authorClassics', { count }),
      // Without a page of the author, the count leads to every story the search finds under the
      // name as the database writes it: a description that is translated on screen (S1-E18-29)
      // finds nothing.
      to:
        author.pageSlug == null
          ? `/search/stories?q=${encodeURIComponent(author.name)}`
          : undefined,
    });
  }
  return <MetaLine facts={facts} />;
}

/**
 * Renders the box.
 *
 * @param props.author - the classic's real author, as get_story_page() sent it
 * @returns the author box
 */
export function ClassicAuthorCard({ author }: { author: ClassicAuthor }) {
  const { t } = useTranslation('reading');
  const { t: pageText } = useStoryPageTranslation();
  const name = classicAuthorName(author.name);
  return (
    <section
      aria-labelledby="classic-author-heading"
      className="flex min-w-0 flex-col gap-3 rounded-card border border-border bg-surface p-6 wrap-anywhere"
    >
      <h2 id="classic-author-heading" className="sr-only">
        {t('storyPage.authorHeading')}
      </h2>
      <div className="flex min-w-0 items-center gap-3">
        <PersonAvatar name={name} handle={null} size="xlarge" />
        <div className="flex min-w-0 flex-col">
          <p className="m-0 font-heading type-subheading break-words text-ink-heading">{name}</p>
          <AuthorFacts author={author} />
        </div>
      </div>
      {author.pageSlug != null && (
        <Link
          to={authorPagePath(author.pageSlug)}
          className="hit-target self-start font-semibold text-link underline underline-offset-3"
        >
          {pageText('authorPage')}
        </Link>
      )}
    </section>
  );
}
