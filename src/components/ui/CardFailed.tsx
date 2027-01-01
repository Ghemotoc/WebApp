/**
 * CardFailed: what stands where a card or a list would be when it couldn't be read (story
 * S1-E20-08a, board R6-Cards, "Something went wrong").
 *
 * It says in plain words what happened and what to do, and its quiet button reads again. A screen
 * reader hears it as it appears (role="alert"; WCAG 2.2, 4.1.3). Only that part of the page is
 * replaced; the rest stays. It looks the same for all three kinds of card.
 * The standard sentence names no cause, because the page can't tell a dropped connection from a
 * server that didn't answer.
 * Who uses it: any page with one of the three kinds of card. What it calls: BoxCard, Button and
 * the "cards" texts.
 */
import { BoxCard } from './BoxCard';
import { Button } from './Button';
import { useCardsTranslation } from './registerCardsTranslations';

/** What the message needs. */
export interface CardFailedProps {
  /** Reads the part again; usually the query's refetch. */
  onTryAgain: () => void;
  /** True while it reads again: the button waits, so a second press can't ask twice. */
  isTryingAgain?: boolean;
  /** What didn't load, in the page's own words; "This part didn't load" when left out. */
  title?: string;
  /** What to do; "Check the connection and try again." when left out. */
  sentence?: string;
  /** The title's place in the page's outline: 2 (the default) or 3. */
  headingLevel?: 2 | 3;
}

/**
 * Renders the message with its button.
 *
 * @param props - see CardFailedProps
 * @returns the box, read out as it appears
 */
export function CardFailed({
  onTryAgain,
  isTryingAgain = false,
  title,
  sentence,
  headingLevel,
}: CardFailedProps) {
  const { t } = useCardsTranslation();
  return (
    <div role="alert" className="min-w-0">
      <BoxCard
        title={title ?? t('failed.title')}
        headingLevel={headingLevel}
        action={
          <Button variant="secondary" onClick={onTryAgain} isLoading={isTryingAgain}>
            {t('failed.tryAgain')}
          </Button>
        }
      >
        <p className="m-0 type-body text-ink">{sentence ?? t('failed.sentence')}</p>
      </BoxCard>
    </div>
  );
}
