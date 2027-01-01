/**
 * NameCard: the paper card at the top of the names' pages with one random name (S1-E3-28; the
 * drawing Robert approved on 31 Dec 2026, 23:37 UTC).
 *
 * It is the home page's passage card: story paper, the raspberry bookmark and a large pale mark,
 * here the name's first letter. The first name arrives with the page. "Surprise me" swaps it in
 * place: no reload, no new address, a short fade and a line for screen readers. The page's
 * language decides which names it picks from.
 * Who shows it: NamesPage. What it calls: useRandomNames → random_character_names().
 */
import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { cn } from '@/lib/utils';

import type { NameCardData, NameLanguage } from '../api/characterNames';
import { useRandomNames } from '../hooks/useCharacterNames';
import { spokenLanguageOf, useNameOrigin } from '../hooks/useNameOrigin';
import { useNamesTranslation } from '../registerNamesTranslations';

import { LoadFailedLine } from './LoadFailedLine';
import { NameMeaning } from './NameMeaning';
import { UseNameLink } from './UseNameLink';

/**
 * The size of the name: a short one is large, a long one still fits the card on one line (the
 * drawing: 88, 72 or 48 px). A phone's card is narrower, so its steps come sooner.
 *
 * @param name - the name
 * @returns the type styles
 */
function nameSizeOf(name: string): string {
  if (name.length <= 5) return 'type-display-1 sm:type-display-hero-m';
  if (name.length <= 7) return 'type-display sm:type-display-hero-m';
  if (name.length <= 10) return 'type-title sm:type-display-1';
  if (name.length <= 14) return 'type-h2 sm:type-display';
  return 'type-subheading sm:type-title';
}

/** What the card needs. */
interface NameCardProps {
  /** The name the page came with. */
  first: NameCardData;
  /** The page's language of names, or null for any. */
  language: NameLanguage | null;
}

/**
 * The name, its meaning and its language. NameCard gives it a key, which starts the fade for a new name.
 *
 * @returns the words on the card
 */
function NameOnCard({ card, language }: { card: NameCardData; language: NameLanguage | null }) {
  const originOf = useNameOrigin();
  return (
    <div className="relative flex flex-col pt-12 transition-opacity duration-150 motion-reduce:transition-none sm:pt-18 starting:opacity-0">
      {/* bdi: a name that runs from right to left still stands at the card's left edge. */}
      <p className={cn('m-0 font-story text-ink-heading wrap-anywhere', nameSizeOf(card.name))}>
        <bdi lang={spokenLanguageOf(card)}>{card.name}</bdi>
      </p>
      <NameMeaning name={card} className="mt-3 type-lead text-ink-heading" />
      {/* On a language's own page a name is that language's, also when others use it too. */}
      <p className="m-0 mt-3 type-meta text-ink-muted">{language?.first_one ?? originOf(card)}</p>
    </div>
  );
}

/**
 * Renders the card.
 *
 * @returns the card with its button and "Use this name"
 */
export function NameCard({ first, language }: NameCardProps) {
  const { t } = useNamesTranslation();
  const surprise = useRandomNames();
  // While the next name is on its way, the one on the card stays.
  const card = surprise.data?.[0] ?? first;
  return (
    <section
      aria-label={t('card.label')}
      className="relative min-w-0 self-center overflow-hidden rounded-card bg-story-paper px-5 pt-6 pb-4 sm:p-8"
    >
      {/* The bookmark, as on the home page's card. It and the letter are raspberry, as drawn: a link's
          color would turn dark inside the pink box. */}
      <span
        aria-hidden="true"
        className="absolute top-0 right-5 h-[43px] w-4 bg-plum-to [clip-path:polygon(0_0,100%_0,100%_100%,50%_calc(100%-7px),0_100%)] sm:right-8"
      />
      {/* The pale first letter is a picture, so screen readers skip it. It has no type step:
          200 px on a phone and 260 px in wider windows, like the quote mark on the home page's card. */}
      <span
        aria-hidden="true"
        data-look-exempt
        style={{ fontSize: 'var(--letter-size)' }}
        className="pointer-events-none absolute -top-6 left-3 [--letter-size:200px] font-story leading-none font-semibold text-plum-to opacity-15 in-data-[theme=night]:opacity-40 select-none sm:-top-8 sm:left-5 sm:[--letter-size:260px]"
      >
        {Array.from(card.name)[0]}
      </span>
      <NameOnCard key={card.name} card={card} language={language} />
      {/* Read out after a press only: on arrival the page is read from its heading. */}
      <p aria-live="polite" className="sr-only">
        {surprise.data?.[0] !== undefined && t('card.announced', { name: card.name })}
      </p>
      <div className="relative mt-5 flex flex-col items-center gap-2 sm:mt-8">
        <div className="flex w-full flex-wrap items-center justify-center gap-x-6 gap-y-2">
          <button
            type="button"
            onClick={() =>
              surprise.mutate({ languageSlug: language?.slug ?? null, letter: null, howMany: 1 })
            }
            className={buttonClassName(
              { variant: 'secondary' },
              'h-auto min-h-11 w-full py-2 sm:w-auto',
            )}
          >
            <ActionIcon name="shuffle" size={20} className="shrink-0" />
            {t('card.surprise')}
          </button>
          <UseNameLink name={card.name} />
        </div>
        {surprise.isError && <LoadFailedLine />}
      </div>
    </section>
  );
}
