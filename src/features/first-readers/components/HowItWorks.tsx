/**
 * HowItWorks: the box beside the First readers page with what happens to the chapter (story
 * S1-E3-24, boards D21 and D21b). Under 1200 px it follows the buttons.
 *
 * Who shows it: FirstReadersPage. What it calls: nothing.
 */
import { CheckIcon } from '@/components/icons/CheckIcon';

import { useFirstReadersTranslation } from '../registerFirstReadersTranslations';

/**
 * Renders the box.
 *
 * @param props.lines - the sentences, already translated
 * @returns the box with a tick before each line
 */
export function HowItWorks({ lines }: { lines: string[] }) {
  const { t } = useFirstReadersTranslation();
  return (
    <aside
      aria-labelledby="first-readers-how"
      className="flex flex-col gap-4 rounded-card border border-border bg-surface p-6"
    >
      <h2 id="first-readers-how" className="m-0 type-subheading text-ink-heading">
        {t('how.heading')}
      </h2>
      <ul className="m-0 flex list-none flex-col gap-3 p-0">
        {lines.map((line) => (
          <li key={line} className="flex gap-3 type-body text-ink">
            <CheckIcon size={18} className="mt-0.5 flex-none text-ink-heading" />
            <span className="min-w-0">{line}</span>
          </li>
        ))}
      </ul>
    </aside>
  );
}
