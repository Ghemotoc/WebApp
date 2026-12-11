/**
 * ThreadSortSegments: the order of a forum's threads as segmented buttons beside the "Threads"
 * heading: Latest activity, Newest threads or Most replies (BOOKS-7; board F03 of the website new
 * look, kit .seg, NEWLOOK-9b; replaces the drop-down of BOOKS-7).
 *
 * The board's track holds three 36 px segments with the picked one in the selected fill; it is a
 * radio group named "Sort threads", so the arrow keys move between the choices.
 * Who uses it: ThreadList. What it calls: CompactSegments.
 */
import { CompactSegments } from '@/components/ui/CompactSegments';

import { threadSorts, type ThreadSort } from '../api/forumThreads';
import { useForumsTranslation } from '../registerForumsTranslations';

/** What the control needs. */
export interface ThreadSortSegmentsProps {
  /** The radios' shared name; a page with two lists gives each its own. */
  name: string;
  value: ThreadSort;
  onChange: (sort: ThreadSort) => void;
}

/**
 * Renders the segments.
 *
 * @returns the radio group
 */
export function ThreadSortSegments({ name, value, onChange }: ThreadSortSegmentsProps) {
  const { t } = useForumsTranslation();
  const options = threadSorts.map((sort) => ({ value: sort, label: t(`list.sort.${sort}`) }));
  return (
    <CompactSegments
      legend={t('list.sortLabel')}
      name={name}
      options={options}
      value={value}
      onChange={onChange}
    />
  );
}
