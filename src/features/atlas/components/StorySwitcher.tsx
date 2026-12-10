/**
 * StorySwitcher: the story picker in the Story Atlas top bar (story S1-E17-02: "it lists every
 * story I write (drafts and published) by title").
 *
 * The shared drop-down (DoD drop-down rule), listing the writer's live stories (deleted ones are
 * in Your writing's "Recently deleted"). Its label ("Story") shows beside it, as board E21 draws
 * it (user stories bundle 6). Picking a story opens its plan; nothing from the other stories
 * shows, because each page reads only its own story's plan. After the stories, each of the
 * writer's series is listed as "<name> (series)" and opens the series Atlas (PREMIUM-2b).
 * Since NEWLOOK-8a it heads the Atlas's left column with its label above it (boards E21 to E34,
 * the kit's .swstory), and sits above the sideways sections line under 1024 px.
 * Who uses it: AtlasFrame. What it calls: useMyStories (the same list as Your writing) and
 * useMySeries.
 */
import { useNavigate } from 'react-router';

import { Select } from '@/components/ui/Select';
import { useMyStories } from '@/features/writing/hooks/useMyStories';

import { useMySeries } from '../hooks/useSeries';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What starts a series' value in the drop-down; a story address has no colon. */
const seriesPrefix = 'series:';

/**
 * Where a pick goes: a story's Atlas, or a series' Atlas.
 *
 * @param value - the picked option's value
 * @returns the address to open
 */
function addressOf(value: string) {
  if (value.startsWith(seriesPrefix)) return `/plan/series/${value.slice(seriesPrefix.length)}`;
  return `/plan/s/${value}`;
}

/**
 * Renders the switcher.
 *
 * @param props.currentSlug - the story open now
 * @param props.id - the drop-down's id (the frame draws one per layout, so each needs its own)
 * @returns the labelled drop-down, or nothing until the list has loaded
 */
export function StorySwitcher({ currentSlug, id }: { currentSlug: string; id: string }) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const { stories, isKnown } = useMyStories();
  const { series } = useMySeries();
  const liveStories = stories.filter((story) => story.deletedAt === null);
  if (!isKnown || liveStories.length === 0) return null;
  // The stories first, then each series as "<name> (series)" (PREMIUM-2b). A series' value
  // starts with the prefix, which no story address can, so the two never mix.
  const options = [
    ...liveStories.map((story) => ({ value: story.slug, label: story.title })),
    ...(series ?? []).map((oneSeries) => ({
      value: `${seriesPrefix}${oneSeries.slug}`,
      label: t('series.items.switcherOption', { name: oneSeries.name }),
    })),
  ];
  return (
    <Select
      id={id}
      label={t('switcher.label')}
      isLabelAbove
      options={options}
      value={currentSlug}
      onChange={(value) => void navigate(addressOf(value))}
    />
  );
}
