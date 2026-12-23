/**
 * LeftOutItems: the items a banned person's copy doesn't hold, each with the reason (S1-E13-10; Laura,
 * LEGAL, 23 Dec 2026: only an item that is illegal to share is left out, and the message says so).
 *
 * Who shows it: AccountCopyPage. What it calls: leftOutItemName().
 */
import type { LeftOutItem } from '../api/leftOutItems';
import { leftOutItemName } from '../lib/leftOutItemName';
import { useAccountCopyTranslation } from '../registerAccountCopyTranslations';

/**
 * Renders the list.
 *
 * @param props.items - the left-out items
 * @returns the heading, the line and the list, or nothing when there are none
 */
export function LeftOutItems({ items }: { items: LeftOutItem[] }) {
  const { t } = useAccountCopyTranslation();
  if (items.length === 0) return null;
  return (
    <div className="flex flex-col gap-2">
      <h3 className="m-0 type-label font-semibold text-ink-heading">{t('leftOutHeading')}</h3>
      <p className="m-0 type-body text-ink-muted">{t('leftOutBody')}</p>
      <ul className="m-0 flex list-disc flex-col gap-1 pl-4 text-ink">
        {items.map((item, index) => (
          <li key={`${item.caseReference}-${index}`} className="break-words">
            {t('item.line', {
              item: leftOutItemName(item, (kind, values) => t(`item.${kind}`, values)),
              reason: t(`reason.${item.reason}`),
              reference: item.caseReference,
            })}
          </li>
        ))}
      </ul>
    </div>
  );
}
