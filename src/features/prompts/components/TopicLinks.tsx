/**
 * TopicLinks: the topics of a kind on its page and on each topic's page, as links (S1-E11-129). The
 * topic on show has a tick and the dark chip, never the color alone.
 *
 * Under 600 px they fold into a white row, "Topics".
 * Who shows it: PromptListPage. What it calls: topicsWithPrompts and PhoneFold.
 */
import { Link } from 'react-router';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { chipClassName } from '@/components/ui/chipStyles';
import { PhoneFold } from '@/components/ui/PhoneFold';
import { useIsPhoneWidth } from '@/components/ui/useIsPhoneWidth';
import {
  promptListPath,
  topicsWithPrompts,
  type TopicCounts,
  type WritingKind,
} from '@/lib/promptLibrary';

import { usePromptsLinks } from '../hooks/usePromptsLinks';
import { usePromptsSay, usePromptsTranslation } from '../registerPromptsTranslations';

/** What the links need. */
interface TopicLinksProps {
  kind: WritingKind;
  /** The topic on show, or null on the kind's own page. */
  current: string | null;
  topics: TopicCounts;
}

/**
 * Renders the links.
 *
 * @returns the navigation, folded on a phone
 */
export function TopicLinks({ kind, current, topics }: TopicLinksProps) {
  const { t } = usePromptsTranslation();
  const say = usePromptsSay();
  const linkTo = usePromptsLinks();
  const isPhone = useIsPhoneWidth();
  const links = (
    <nav aria-label={t('topic.topics')} className="flex flex-wrap gap-2 max-[600px]:pb-4">
      {topicsWithPrompts(topics, kind).map((topic) => (
        <Link
          key={topic}
          to={linkTo(promptListPath(kind, topic))}
          aria-current={topic === current ? 'page' : undefined}
          className={chipClassName(topic === current)}
        >
          {topic === current && <CheckIcon />}
          <span className="min-w-0 truncate py-1">{say(`topics.${kind}.${topic}.label`)}</span>
        </Link>
      ))}
    </nav>
  );
  if (!isPhone) return links;
  return (
    <PhoneFold
      level={2}
      heading={t('topic.topics')}
      className="rounded-field bg-surface-inner px-4"
    >
      {links}
    </PhoneFold>
  );
}
