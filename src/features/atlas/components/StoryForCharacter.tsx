/**
 * StoryForCharacter: "Which story?" on the page that makes a character (S1-E21-10).
 *
 * With one story there is nothing to ask, so its title stands as a line. More than six scroll inside
 * the box. They are real radio buttons, so the arrow keys move between them (WCAG 2.2, 1.3.1).
 * Who shows it: NewCharacterForm. It calls nothing.
 */
import { choiceRowClassName } from '@/components/ui/choiceRowStyles';
import { useNamesTranslation } from '@/features/names/registerNamesTranslations';
import { cn } from '@/lib/utils';

/** One of the writer's stories. */
export interface StoryChoice {
  slug: string;
  title: string;
}

/** How many stories show before the list scrolls. */
const storiesInView = 6;

/**
 * Renders the question, or the one story.
 *
 * @param props.stories - the writer's stories, the one edited last first; at least one
 * @param props.pickedSlug - the chosen story
 * @param props.onPick - chooses another
 * @returns the radio buttons or the line
 */
export function StoryForCharacter(props: {
  stories: StoryChoice[];
  pickedSlug: string;
  onPick: (slug: string) => void;
}) {
  const { t } = useNamesTranslation();
  const { stories, pickedSlug, onPick } = props;
  if (stories.length === 1) {
    return <p className="m-0 type-body wrap-anywhere text-ink-muted">{stories[0]?.title}</p>;
  }
  return (
    <fieldset className="m-0 min-w-0 border-0 p-0">
      <legend className="mb-2 p-0 type-label font-semibold text-ink-heading">
        {t('use.story')}
      </legend>
      <div
        className={cn(
          'flex flex-col rounded-field bg-surface-inner px-4',
          // Six rows and the top of the seventh, so a reader sees that there is more.
          stories.length > storiesInView && 'max-h-90 overflow-y-auto overscroll-contain',
        )}
      >
        {stories.map((story) => (
          <label
            key={story.slug}
            className={cn(
              choiceRowClassName,
              'flex-nowrap border-hairline py-3 font-normal not-first:border-t',
            )}
          >
            <input
              type="radio"
              name="story-for-character"
              checked={story.slug === pickedSlug}
              onChange={() => onPick(story.slug)}
              className="size-6 shrink-0 cursor-pointer accent-(--chip-on)"
            />
            <span className="min-w-0 wrap-anywhere">{story.title}</span>
          </label>
        ))}
      </div>
    </fieldset>
  );
}
