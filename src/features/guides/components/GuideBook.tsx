/**
 * GuideBook: the book that shows a guide's idea at work, in a lilac box after the exercise (boards
 * A13n-Guide .book; story S1-E11-123; it stood inside the first step before).
 *
 * Staff's heading and a line from the book, or "Book, Author" as the title without them (S1-E11-126),
 * and staff's words; when the guide links to a story in the library,
 * also its cover and the button to read it. The story is asked for as this reader sees it
 * (get_story_page), so the box is left out when they may not open it: taken down, blocked, rated
 * above their age or hidden in their country. While the answer is on its way nothing shows, so a
 * button never appears and goes.
 * Who shows it: GuidePage. What it calls: CmsMarkdown, useStoryPage, StoryCoverArt and DrawnCover.
 */
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import type { StoryPageData } from '@/features/reading/api/storyPage';
import { useStoryPage } from '@/features/reading/hooks/useStoryPage';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { withBrand } from '@/features/website/lib/brandText';
import { coverWriterName } from '@/lib/coverWriterName';
import { languageAttributes } from '@/lib/text-direction';
import type { GuideExample } from '@/schemas/guides';

import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideWords } from './blocks/GuideWords';

/** A story's address: "/s/the-metamorphosis", with or without a language in front. */
const storyAddress = /^(?:\/[a-z]{2})?\/s\/([^/?#]+)/;

/** The cover's width in the box. */
const coverWidth = 'w-[120px] shrink-0 sm:w-[168px]';

/**
 * The linked story's cover; the title stands beside it as text.
 *
 * @param props.story - the story as this reader sees it
 * @returns the cover
 */
function BookCover({ story }: { story: StoryPageData }) {
  return (
    <StoryCoverArt
      story={story}
      className={coverWidth}
      drawn={
        <DrawnCover
          title={story.title}
          penName={coverWriterName(story.writer)}
          choice={resolveCoverChoice(story)}
          size="card"
          isDecorative
          className={coverWidth}
        />
      }
    />
  );
}

/** What the box needs. */
interface GuideBookProps {
  example: GuideExample;
  /** The guide's language, for the words. */
  language: string;
}

/**
 * The words of the box: the heading, a line from the book, why it is here and the book's name.
 *
 * @param props.example - the book and staff's words
 * @param props.language - the guide's language
 * @returns the words
 */
function BookWords({ example, language }: GuideBookProps) {
  const bookName = `${example.title}, ${example.author}`;
  return (
    <div {...languageAttributes(language)} className="flex min-w-0 flex-col gap-2 lg:flex-1">
      <h2 className="m-0 type-h2 wrap-anywhere text-ink-heading">
        {withBrand(example.heading ?? bookName)}
      </h2>
      {example.quote && (
        <blockquote className="m-0">
          <GuideWords markdown={example.quote} language={language} look="story" />
        </blockquote>
      )}
      <CmsMarkdown markdown={example.text} language={language} isArticle />
      {/* The book's name, when the heading says something else. */}
      {example.heading && <p className="m-0 type-meta">{withBrand(bookName)}</p>}
    </div>
  );
}

/**
 * Renders the box.
 *
 * @param props.example - the book, its author, the words and the optional link
 * @param props.language - the guide's language
 * @returns the aside, or null when the linked story isn't for this reader
 */
export function GuideBook({ example, language }: GuideBookProps) {
  const { t } = useGuidesTranslation();
  // Step 1: only one of our own addresses is followed; anything else stays plain words.
  const isOurs = example.link.startsWith('/') && !example.link.startsWith('//');
  const link = isOurs ? example.link : '';
  // Step 2: a linked story shows only to a reader who can open it.
  const slug = storyAddress.exec(link)?.[1] ?? '';
  const { story } = useStoryPage(slug);
  if (slug !== '' && (story === null || story.unavailableHere)) return null;
  return (
    <aside
      aria-label={t('guides.exampleLabel')}
      className="flex flex-col items-start gap-6 rounded-card border border-hero-line bg-hero p-6 sm:flex-row sm:items-center sm:gap-10 sm:p-10"
    >
      {story !== null && <BookCover story={story} />}
      {/* The button stands under the words on a phone and a tablet, beside them from 1024 px. */}
      <div className="flex min-w-0 flex-1 flex-col items-start gap-6 lg:flex-row lg:items-center lg:gap-10">
        <BookWords example={example} language={language} />
        {link !== '' && (
          <Link to={link} className={buttonClassName({ variant: 'secondary' }, 'lg:shrink-0')}>
            {t('guides.readExample')}
          </Link>
        )}
      </div>
    </aside>
  );
}
