/**
 * LoadFailedLine: the plain line that says something new couldn't be loaded, where it happened
 * (S1-E3-28). What is already on the page stays.
 *
 * Who shows it: NameCard, TenNames, HelpMePick and the card with a writing prompt. What it calls: nothing outside the locale files.
 */
import { useTranslation } from 'react-i18next';

/**
 * Renders the line.
 *
 * @returns the line, read out as it appears
 */
export function LoadFailedLine() {
  const { t } = useTranslation();
  return (
    <p role="alert" className="m-0 type-meta text-ink-heading">
      {t('website.readFailed')}
    </p>
  );
}
