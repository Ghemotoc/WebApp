/**
 * SpacesMoreRow: "Show 20 more" with "4 of 34 spaces" beside it, under a list on the Spaces page
 * (NEWLOOK-9b, board F06, kit `.thmore`).
 *
 * Who uses it: SpacesJoinedSection and SpacesMoreSection. What it calls: nothing; the list
 * reads the next page. With nothing more to read only the count stays, so the list reads whole.
 */
import { Button } from '@/components/ui/Button';

import { useSpacesTranslation } from '../registerSpacesTranslations';

/** What the row needs. */
export interface SpacesMoreRowProps {
  shown: number;
  total: number | null;
  pageSize: number;
  hasMore: boolean;
  isLoadingMore: boolean;
  onShowMore: () => void;
}

/**
 * Renders the button and the count.
 *
 * @returns the row
 */
export function SpacesMoreRow(props: SpacesMoreRowProps) {
  const { t } = useSpacesTranslation();
  return (
    <div className="flex flex-wrap items-center gap-4">
      {props.hasMore && (
        <Button variant="secondary" onClick={props.onShowMore} disabled={props.isLoadingMore}>
          {t('list.showMore', { count: props.pageSize })}
        </Button>
      )}
      {props.total !== null && (
        <p className="m-0 type-meta text-ink-muted" aria-live="polite">
          {t('list.shownOf', { count: props.total, shown: props.shown })}
        </p>
      )}
    </div>
  );
}
