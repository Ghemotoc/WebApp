/**
 * HubPromptPicks: Prompt picks under the prompt of the week on the Writers' hub (board A03,
 * drawn there as "Last Sunday's shelf"; NEWLOOK-3c). Robert asked for an evergreen, staff-run
 * community feature (5 Dec 2026, 17:05 UTC): staff pick up to three stories from a recent
 * prompt in Staff › Hub, and the section hides while the switch is off or nothing is picked.
 * Layout from the board (kit .sunday): a 24 px heading, then three boxes in a row from 768 px
 * (one under the other below), each a link with the title, "writer · likes · reads" and a
 * chevron.
 * Who shows it: WritersHubPage, after HubPrompt. What it calls: useHubPromptPicks.
 */
import { Link } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';

import type { PickedStory } from '../api/hubPromptPicks';
import { useHubPromptPicks } from '../hooks/useHubPromptPicks';
import { useHubTranslation } from '../registerHubTranslations';

/**
 * One picked story as a box link.
 *
 * @param props.story - the story
 * @returns the list item
 */
function PickedStoryBox({ story }: { story: PickedStory }) {
  const { t, i18n } = useHubTranslation();
  // Numbers in the reader's language ("2,140" or "2.140").
  const numbers = new Intl.NumberFormat(i18n.language);
  const meta = [
    story.writerHandle,
    t('hub.promptPicks.likes', { count: story.likes, formatted: numbers.format(story.likes) }),
    t('hub.promptPicks.reads', { count: story.reads, formatted: numbers.format(story.reads) }),
  ].join(' · ');
  return (
    <li className="min-w-0">
      <Link
        to={`/s/${encodeURIComponent(story.slug)}`}
        className="flex min-h-19 items-center justify-between gap-3 rounded-field bg-paper px-4 py-3 text-ink no-underline hover:underline"
      >
        <span className="grid min-w-0 gap-1">
          <span className="type-label font-semibold break-words text-ink-heading">
            {story.title}
          </span>
          <span className="type-meta text-ink-muted">{meta}</span>
        </span>
        <ChevronRightIcon size={18} className="shrink-0 text-ink-muted" />
      </Link>
    </li>
  );
}

/**
 * Renders the section, or nothing while there is nothing to show.
 *
 * @returns the section
 */
export function HubPromptPicks() {
  const { t } = useHubTranslation();
  const { picks } = useHubPromptPicks();
  // A failed read hides the section too: it is a bonus, and the prompt above still works.
  if (picks === null) return null;
  return (
    <section aria-labelledby="hub-prompt-picks" className="flex flex-col gap-3">
      <h2 id="hub-prompt-picks" className="m-0 type-heading text-ink-heading">
        {t('hub.promptPicks.heading')}
      </h2>
      <ul className="m-0 grid list-none grid-cols-1 gap-2 p-0 md:grid-cols-3 md:gap-4">
        {picks.stories.map((story) => (
          <PickedStoryBox key={story.storyId} story={story} />
        ))}
      </ul>
    </section>
  );
}
