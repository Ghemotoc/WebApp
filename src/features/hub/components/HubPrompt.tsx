/**
 * HubPrompt: the prompt of the week on the Writers' hub and on Home (bundle GAPS-12c; redrawn as
 * one quote card in HUBMATCH-1, board A03 v49 by day and v38 at night, Robert, 28 Nov 2026: "the
 * Hub must look exactly as drawn"; the empty card is HUBMATCH-5, Robert's decision of 20:18 UTC).
 *
 * Everything sits inside one card (the .prompt-card styles in src/styles/index.css): a big curly
 * opening mark in the accent colour, a small capital label, the prompt in the reader's language in
 * Literata italic, a meta line with how many writers started a story from it and how long it still
 * runs, then "Write from this prompt" (the main button; the new-story screen remembers the prompt)
 * and "Another prompt" (a text button), which pages through the earlier ones and back to the
 * first. An earlier prompt can still be written from; it only loses "ends in". With no prompt yet
 * the card keeps its box and label with one quiet line, no mark and no buttons, and fills itself
 * once staff add a prompt.
 * Who shows it: WritersHubPage and HubToolsSection (Home). What it calls: useHubPrompts →
 * writers_hub_prompts().
 */
import { useId, useState } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';

import type { HubPrompt as HubPromptRow } from '../api/hubPrompts';
import { useHubPrompts } from '../hooks/useHubPrompts';
import { daysUntilClose } from '../lib/hubDates';
import { useHubTranslation } from '../registerHubTranslations';

/**
 * The small line under the prompt: how many writers tried it and, this week, how long it runs.
 *
 * @param props.prompt - the prompt shown
 * @param props.now - today, for the days left
 * @returns the line, or nothing when there is nothing to say yet
 */
function PromptFacts({ prompt, now }: { prompt: HubPromptRow; now: Date }) {
  const { t } = useHubTranslation();
  const facts: string[] = [];
  // Step 1: the count shows from the first writer, so a new prompt doesn't read "0 writers".
  if (prompt.writerCount > 0) facts.push(t('hub.prompt.tried', { count: prompt.writerCount }));
  // Step 2: only this week's prompt is still running.
  if (prompt.isCurrent) {
    const daysLeft = daysUntilClose(prompt.endsOn, now);
    facts.push(
      daysLeft === 0 ? t('hub.prompt.endsToday') : t('hub.prompt.endsIn', { count: daysLeft }),
    );
  }
  if (facts.length === 0) return null;
  return <MetaLine facts={facts.map((text) => ({ text }))} />;
}

/** The heading level: h2 in the hub's main column, h3 inside Home's "Tools" band. */
type HeadingLevel = 'h2' | 'h3';

/**
 * The card while staff have written no prompt yet (HUBMATCH-5): the box and the label stay in
 * place with one quiet line, so the section keeps its place on the page.
 *
 * @param props.headingId - the label's id, which names the section
 * @param props.Heading - the heading element to use
 * @returns the empty card
 */
function EmptyPromptCard({ headingId, Heading }: { headingId: string; Heading: HeadingLevel }) {
  const { t } = useHubTranslation();
  return (
    <section
      aria-labelledby={headingId}
      className="prompt-card prompt-card--empty"
      data-look-exempt="board A03 quote card, values from the board (HUBMATCH-1)"
    >
      <Heading id={headingId} className="prompt-card__label">
        {t('hub.prompt.eyebrow')}
      </Heading>
      <p className="m-0 text-ink-muted">{t('hub.prompt.empty')}</p>
    </section>
  );
}

/**
 * Renders the card.
 *
 * @param props.now - today, for the days left
 * @param props.headingLevel - h2 on the hub (the default), h3 inside Home's band
 * @returns the quote card, the empty card, or a plain message when the prompts can't be read
 */
export function HubPrompt({
  now,
  headingLevel = 'h2',
}: {
  now: Date;
  headingLevel?: HeadingLevel;
}) {
  const { t, i18n } = useHubTranslation();
  const { prompts, loadFailed } = useHubPrompts();
  // Which prompt shows: 0 is the newest; "Another prompt" moves to the next and wraps round.
  const [shownIndex, setShownIndex] = useState(0);
  const headingId = useId();
  const Heading = headingLevel;
  if (loadFailed) return <Notice tone="error">{t('hub.prompt.loadFailed')}</Notice>;
  // The list can shrink while the card is open (staff delete one), so the index stays inside it.
  const prompt = prompts[shownIndex % Math.max(prompts.length, 1)];
  if (prompt === undefined) return <EmptyPromptCard headingId={headingId} Heading={Heading} />;
  const words = i18n.language === 'ro' ? prompt.promptRo : prompt.promptEn;
  return (
    <section
      aria-labelledby={headingId}
      className="prompt-card prompt-card--quoted"
      data-look-exempt="board A03 quote card, values from the board (HUBMATCH-1)"
    >
      {/* Step 1: the small label; the curly mark is drawn by the card's ::before, as decoration. */}
      <Heading id={headingId} className="prompt-card__label">
        {prompt.isCurrent ? t('hub.prompt.eyebrow') : t('hub.prompt.earlierEyebrow')}
      </Heading>
      {/* Step 2: the prompt itself, announced when "Another prompt" swaps the words. */}
      <blockquote className="m-0">
        <p aria-live="polite" className="prompt-card__quote">
          {words}
        </p>
      </blockquote>
      {/* Step 3: the facts, then the two buttons inside the card. */}
      <PromptFacts prompt={prompt} now={now} />
      <div className="prompt-card__actions">
        <Link to={`/write/new?prompt=${prompt.promptId}`} className={buttonClassName()}>
          {t('hub.prompt.write')}
        </Link>
        {prompts.length > 1 && (
          <Button variant="text" onClick={() => setShownIndex((shownIndex + 1) % prompts.length)}>
            {t('hub.prompt.another')}
          </Button>
        )}
      </div>
    </section>
  );
}
