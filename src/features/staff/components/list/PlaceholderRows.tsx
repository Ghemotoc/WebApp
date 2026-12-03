/**
 * PlaceholderRows: grey rows in a staff list's place while it loads (story S1-E11-45: "Slow:
 * grey placeholder rows after 300 ms, never a spinner"; design books item 15).
 *
 * Nothing shows for the first 300 ms (most reads answer sooner), then a few grey bars as tall as
 * real rows, so nothing jumps when the rows arrive. The bars are hidden from screen readers; one
 * "Loading the list" line says it instead, inside an aria-busy region.
 * Who shows it: a staff list page while its first page loads. What it calls: useShowAfter.
 */
import { useTranslation } from 'react-i18next';

import { useShowAfter } from '@/lib/loading/useShowAfter';

/** How many grey rows stand in for the list. */
const ROW_COUNT = 6;

/**
 * Renders the grey rows after 300 ms, or nothing before then.
 *
 * @returns the waiting rows, or null
 */
export function PlaceholderRows() {
  const { t } = useTranslation('staff');
  const isShown = useShowAfter();
  if (!isShown) return null;
  return (
    <div aria-busy="true" className="flex flex-col">
      <p className="sr-only">{t('list.loading')}</p>
      <ul aria-hidden="true" className="m-0 flex list-none flex-col p-0">
        {Array.from({ length: ROW_COUNT }, (_, index) => (
          <li key={index} className="flex items-center gap-4 border-b border-border py-4">
            <div className="h-4 w-1/3 rounded-full bg-hairline motion-safe:animate-pulse" />
            <div className="h-4 w-1/4 rounded-full bg-hairline motion-safe:animate-pulse" />
            <div className="h-4 w-1/6 rounded-full bg-hairline motion-safe:animate-pulse" />
          </li>
        ))}
      </ul>
    </div>
  );
}
