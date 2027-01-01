/**
 * PremiumNote: the one note a free account meets at a premium feature or a limit, once premium
 * closes (story PREMIUM-1; board E44, class pm-note).
 *
 * One shape everywhere: the Premium label, one sentence naming the limit or the feature, an
 * optional second line (such as "Everything you already made stays"), and "What premium adds". It
 * shows right under the button that was pressed, never over the writer's work, and buttons stay
 * pressable (design books item 9). No blurred charts, no made-up numbers. While premium is open to
 * all it never shows, and nothing else names a plan on a member page either (V87, Robert,
 * 12 Dec 2026: plan details live only in Settings › Plan, /c/plans and Help). Drawn as board E44
 * draws it (NEWLOOK-8b): the lilac box with the gem icon, "Premium · <sentence>" on one line, then
 * the quieter line and the raspberry "What premium adds".
 * Who shows it: FreeLimitRefusal (after the database refuses an add at a free limit), and the
 * series Atlas, the Atlas download and Story stats once premium closes. What it calls: ActionIcon.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';

import { usePremiumTranslation } from '../registerPremiumTranslations';

/** Where "What premium adds" leads: the Help page about the plans (S1-E21-02). */
export const premiumHelpPath = '/help/plans-and-free-pro';

/** What the note says. */
interface PremiumNoteProps {
  /** The one sentence naming the limit or the feature, already translated. */
  sentence: string;
  /** An optional quieter line under it, already translated. */
  detail?: string;
}

/**
 * Renders the note.
 *
 * @returns the note, as a note for screen readers
 */
export function PremiumNote({ sentence, detail }: PremiumNoteProps) {
  const { t } = usePremiumTranslation();
  return (
    <div
      role="note"
      data-testid="premium-note"
      className="flex items-start gap-3 rounded-card border border-hero-line bg-hero px-4 py-4"
    >
      <ActionIcon name="gem" size={18} className="mt-1 shrink-0 text-ink-heading" />
      <div className="flex min-w-0 flex-col gap-1">
        <p className="m-0 type-body text-ink">
          <strong className="font-semibold text-ink-heading">{t('label')}</strong> · {sentence}
        </p>
        {detail !== undefined && <p className="m-0 type-meta text-ink-muted">{detail}</p>}
        <Link to={premiumHelpPath} className="w-fit type-body text-link underline">
          {t('whatPremiumAdds')}
        </Link>
      </div>
    </div>
  );
}
