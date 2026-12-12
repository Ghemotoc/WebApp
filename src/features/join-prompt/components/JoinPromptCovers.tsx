/**
 * JoinPromptCovers: the row of five story covers at the top of the join prompt (board A19, kit
 * `.jpcov`): real stories picked at random, each a link to its story page.
 *
 * Who shows it: JoinPromptDialog. What it calls: StoryCoverArt and DrawnCover, as every card does.
 * Each link is named "Title by writer", the words the cover draws on its label (canvas V92); the
 * cover itself is decoration.
 */
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { coverWriterName } from '@/lib/coverWriterName';

import { useJoinPromptTranslation } from '../registerJoinPromptTranslations';

/** What the row needs. */
interface JoinPromptCoversProps {
  /** Up to five stories. */
  stories: ListedStory[];
  /** Called when a cover is followed, so the dialog closes as the story opens. */
  onFollow: () => void;
}

/**
 * Renders the row, or nothing when there is no story to show.
 *
 * @returns the list of cover links
 */
export function JoinPromptCovers({ stories, onFollow }: JoinPromptCoversProps) {
  const { t } = useJoinPromptTranslation();
  if (stories.length === 0) return null;
  return (
    <ul aria-label={t('dialog.covers')} className="m-0 grid list-none grid-cols-5 gap-3 p-0">
      {stories.map((story) => (
        <li key={story.id}>
          <Link
            to={`/s/${story.slug}`}
            onClick={onFollow}
            aria-label={t('dialog.coverName', {
              title: story.title,
              writer: story.writer.displayName,
            })}
            className="block rounded-cover"
          >
            <StoryCoverArt
              story={story}
              className="w-full"
              drawn={
                <DrawnCover
                  title={story.title}
                  penName={coverWriterName(story.writer)}
                  choice={resolveCoverChoice(story)}
                  size="tile"
                  isDecorative
                  className="w-full"
                />
              }
            />
          </Link>
        </li>
      ))}
    </ul>
  );
}
