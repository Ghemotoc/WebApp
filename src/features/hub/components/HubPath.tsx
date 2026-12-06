/**
 * HubPath: the learning path on the Writers' hub (bundle GAPS-12g; since NEWLOOK-3c drawn as on
 * board A03 of the website new look, kit .steps7).
 *
 * The heading and "A short lesson and a small task each day.", then the seven days one under
 * another, "Day N · title", each with a round mark: filled with a tick once done, outlined in
 * raspberry and in bold for the next open day, a thin edge for later days. Each day opens its
 * lesson. Under them one quiet button: "Start day 1"
 * before any tick, "Continue day N" for the first day still open, or "Read the path again" once
 * every day is done. The lessons open at /hub/path.
 * Since NEWLOOK-4d the Guides home (board A11) shows the same path as a side box: a page-coloured
 * box with a hairline edge, the heading in the subheading type and the small quiet button.
 * Who shows it: WritersHubPage, and GuidesHomePage as a side box. What it calls: useLearningPath and learningPath.ts.
 */
import { Link } from 'react-router';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { cn } from '@/lib/utils';

import type { LearningStep } from '../api/hubPath';
import { useLearningPath } from '../hooks/useLearningPath';
import { nextOpenDay } from '../lib/learningPath';
import { useHubTranslation } from '../registerHubTranslations';
import { languageAttributes } from '@/lib/text-direction';

/**
 * The quiet button under the days.
 *
 * @param props.steps - the seven days
 * @param props.isSmall - the 36 px button of a side box (board A11)
 * @returns the link
 */
function ContinueLink({ steps, isSmall }: { steps: LearningStep[]; isSmall: boolean }) {
  const { t } = useHubTranslation();
  const nextDay = nextOpenDay(steps);
  const hasStarted = steps.some((step) => step.isDone);
  // Step 1: the words: every day done, somewhere in the middle, or not started.
  let label = t('hub.path.start');
  if (nextDay === null) label = t('hub.path.readAgain');
  else if (hasStarted) label = t('hub.path.continue', { day: nextDay });
  return (
    <Link
      to={`/hub/path?day=${nextDay ?? 1}`}
      className={buttonClassName({ variant: 'secondary', size: isSmall ? 'small' : 'md' })}
    >
      {label}
    </Link>
  );
}

/**
 * The round mark's look: filled for a done day, a raspberry outline for the next, a thin edge else.
 *
 * @param step - the day
 * @param isNext - whether it is the next open day
 * @returns the classes
 */
function dayMarkClasses(step: LearningStep, isNext: boolean): string {
  if (step.isDone) return 'bg-chip-on text-chip-on-text';
  if (isNext) return 'border-2 border-primary text-ink-heading';
  return 'border border-control-border text-ink-heading';
}

/**
 * One day's row: the number (a tick once done) in a small round mark, then "Day N · title".
 *
 * @param props.step - the day
 * @param props.isNext - whether it is the next open day (bold, its mark outlined in raspberry)
 * @returns the list item
 */
function DayRow({ step, isNext }: { step: LearningStep; isNext: boolean }) {
  const { t, i18n } = useHubTranslation();
  // Done, the next open day, or still to come: in words for screen readers, as well as the look.
  let state = t('hub.path.notStarted');
  if (step.isDone) state = t('hub.path.done');
  else if (isNext) state = t('hub.path.next');
  return (
    <li className="border-b border-hairline">
      <Link
        to={`/hub/path?day=${step.day}`}
        aria-current={isNext ? 'step' : undefined}
        className={cn(
          'flex items-center gap-4 py-3 no-underline hover:underline',
          isNext ? 'font-semibold text-ink-heading' : 'text-ink',
        )}
      >
        {/* Step 1: the round mark: filled with a tick once done, outlined for the next day. */}
        <span
          aria-hidden="true"
          className={cn(
            'inline-flex size-7 flex-none items-center justify-center rounded-full type-meta font-semibold',
            dayMarkClasses(step, isNext),
          )}
        >
          {step.isDone ? <CheckIcon /> : step.day}
        </span>
        {/* Step 2: "Day N · title". HUBMATCH-2 (audit item 2): words wrap whole and hyphenate in
            the page's language; break-words is only the last resort for a very long word. */}
        <span
          {...languageAttributes(i18n.language)}
          className="min-w-0 type-body break-words hyphens-auto"
        >
          {t('hub.path.dayNumber', { day: step.day })} ·{' '}
          {i18n.language === 'ro' ? step.titleRo : step.titleEn}
        </span>
        <span className="sr-only">({state})</span>
      </Link>
    </li>
  );
}

/**
 * Renders the path.
 *
 * @param props.isSideBox - drawn as the Guides home's side box (board A11), not a hub section
 * @returns the section, or nothing when staff have not written the days yet
 */
export function HubPath({ isSideBox = false }: { isSideBox?: boolean }) {
  const { t } = useHubTranslation();
  const { steps, loadFailed } = useLearningPath();
  if (loadFailed) return <Notice tone="error">{t('hub.path.loadFailed')}</Notice>;
  if (steps.length === 0) return null;
  const nextDay = nextOpenDay(steps);
  return (
    <section
      aria-labelledby="hub-path"
      className={cn(
        'flex flex-col gap-3',
        isSideBox && 'rounded-card border border-border bg-paper p-6',
      )}
    >
      <div className="flex flex-col gap-1">
        <h2 id="hub-path" className={cn('m-0', isSideBox ? 'type-subheading' : 'type-h2')}>
          {t('hub.path.heading')}
        </h2>
        <p className="m-0 text-ink-muted">{t('hub.path.intro')}</p>
      </div>
      {/* The seven days one under another, a hairline under each (board A03, kit .steps7). */}
      <ol aria-label={t('hub.path.listLabel')} className="m-0 flex list-none flex-col p-0">
        {steps.map((step) => (
          <DayRow key={step.day} step={step} isNext={step.day === nextDay} />
        ))}
      </ol>
      <ButtonRow className="mt-1">
        <ContinueLink steps={steps} isSmall={isSideBox} />
      </ButtonRow>
    </section>
  );
}
