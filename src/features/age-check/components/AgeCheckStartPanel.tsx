/**
 * AgeCheckStartPanel: the selfie, what we keep and "Continue with Didit" (story S1-E2-08, part 08a;
 * board H09; one way instead of two since S1-E2-26: Didit takes only a selfie, Robert, 11 Dec 2026).
 *
 * Who shows it: AgeCheckPage, when a check can start. What it calls: StartAgeCheckButton.
 */
import { useTranslation } from 'react-i18next';

import { StartAgeCheckButton } from './StartAgeCheckButton';

/**
 * Renders the panel.
 *
 * @returns the selfie's explanation, the start button and the "What we keep" line
 */
export function AgeCheckStartPanel() {
  const { t } = useTranslation('account');
  return (
    <div className="flex flex-col gap-4">
      {/* How the check works, and who runs it (GDPR art. 12 and 13). */}
      <section
        aria-labelledby="age-check-methods-heading"
        className="flex flex-col gap-1 rounded-card border border-border bg-surface p-4"
      >
        <h2
          id="age-check-methods-heading"
          className="m-0 font-heading type-subheading font-bold text-ink-heading"
        >
          {t('ageCheck.methodsHeading')}
        </h2>
        <p className="m-0 type-body text-ink-muted">{t('ageCheck.selfieBody')}</p>
      </section>
      <div className="flex flex-col gap-2">
        <StartAgeCheckButton label={t('ageCheck.start')} />
        <p className="m-0 type-body text-ink-muted">{t('ageCheck.startHint')}</p>
      </div>
      {/* Criterion 5 and CLAUDE.md rule 5: only the result, its date and its method are kept. */}
      <p className="m-0 rounded-card bg-tint p-4 type-body text-ink-muted">
        <strong className="text-ink-heading">{t('ageCheck.keptLabel')}</strong>{' '}
        {t('ageCheck.keptBody')}
      </p>
    </div>
  );
}
