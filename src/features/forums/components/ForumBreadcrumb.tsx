/**
 * ForumBreadcrumb: "Forums › Writing craft › First chapters", every step but the last a link
 * (bundle FORUMS-1, parts a and b; S1-E8-01, S1-E8-02; boards 5.1 and 5.2).
 *
 * Who uses it: ForumPage (the last step is the forum), NewThreadPage and ThreadPage (every forum
 * step is a link and the last step is the page's own name). A thread in a space (FORUMS-2a,
 * S1-E8-06) shows "Forums › Spaces › the space › the thread" instead, because a space's forum
 * has no place in the forum index. The shared Breadcrumb draws it, with the small chevron between
 * the steps (S1-E3-23).
 */
import { Breadcrumb, type BreadcrumbStep } from '@/components/ui/Breadcrumb';

import type { ForumEntry } from '../api/forumIndex';
import type { ForumThreadSpace } from '../api/forumThreads';
import { useForumsTranslation } from '../registerForumsTranslations';

/** What the breadcrumb needs. */
export interface ForumBreadcrumbProps {
  /** The forums from the category down. */
  path: ForumEntry[];
  /** The page's own name after the forums (a thread's title); without it the last forum is current. */
  current?: string;
  /** The space the page belongs to; when given, it takes the forums' place (FORUMS-2a). */
  space?: ForumThreadSpace | null;
}

/**
 * The steps that are links: the space's two steps for a page in a space, else the forums above.
 *
 * @param props - the breadcrumb's path, current name and space
 * @param spacesName - "Spaces", in the reader's language
 * @returns the steps, in order
 */
function linkedSteps(props: ForumBreadcrumbProps, spacesName: string): BreadcrumbStep[] {
  const space = props.space ?? null;
  if (space !== null)
    return [
      { label: spacesName, to: '/spaces' },
      { label: space.name, to: `/spaces/${space.slug}` },
    ];
  // Without a current name the last forum is the page itself, so it is not a link.
  const forums = props.current === undefined ? props.path.slice(0, -1) : props.path;
  return forums.map((forum) => ({ label: forum.name, to: `/forums/${forum.slug}` }));
}

/**
 * Renders the breadcrumb.
 *
 * @returns the navigation landmark named "Where you are"
 */
export function ForumBreadcrumb({ path, current, space = null }: ForumBreadcrumbProps) {
  const { t } = useForumsTranslation();
  const linked = linkedSteps({ path, current, space }, t('space.spaces'));
  const currentName = current ?? path.at(-1)?.name ?? '';
  return (
    <Breadcrumb
      label={t('forum.breadcrumb')}
      steps={[{ label: t('title'), to: '/forums' }, ...linked, { label: currentName }]}
    />
  );
}
