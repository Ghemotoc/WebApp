/**
 * AboutNumbers: the live numbers, the last section of the About us page (S1-E5-15; Robert,
 * 22 Dec 2026, 20:58 to 21:07 UTC): members, the countries where most members are, works by
 * members, languages, classic authors and classic works, each on its own card tint, never dark.
 *
 * Not one of the staff's blocks, because its numbers come from the database and nobody types them.
 * A number that is 0 or 1 has no card, nor have the countries while none has 5 members, and the others
 * close up (S1-E5-47), down to a single card. With no card left, or when the numbers can't be read, the whole
 * section is left out: never a 0 and never an error.
 * Who shows it: LandingPageScreen, on /c/about only, as a lazy chunk.
 * What it calls: useAboutNumbers, aboutNumberCards, CountingNumber, AboutCountries, AboutMotionStyles (the classic
 * authors' card is a grey box by day and as grey as the others at night) and wholeNumberWords().
 */
import { AboutIcon, type AboutIconName } from '@/components/icons/AboutIcon';
import { wholeNumberWords } from '@/lib/whole-number';
import type { LandingLanguage } from '@/schemas/landingPages';

import type { AboutNumbers as AboutNumbersData } from '../../api/aboutNumbers';
import { useAboutNumbers } from '../../hooks/useAboutNumbers';
import { aboutNumberCards, type AboutCard, type AboutCardName } from '../../lib/aboutNumberCards';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

import { AboutCountries } from './AboutCountries';
import { AboutMotionStyles } from './AboutMotionStyles';
import { AboutSectionHeading } from './AboutSectionHeading';
import { CountingNumber } from './CountingNumber';

/** A card's room, corners and the space between its icon and its number, as on the board. */
const cardShape =
  'flex min-h-42 flex-col justify-between gap-6 rounded-card px-4 py-5 text-on-card min-[600px]:min-h-52 min-[600px]:p-6';

/** The width classes, by the number of columns out of twelve on large screens. */
const columnClasses: Record<number, string> = {
  3: 'lg:col-span-3',
  4: 'lg:col-span-4',
  6: 'lg:col-span-6',
  8: 'lg:col-span-8',
  12: 'lg:col-span-12',
};

/** What each card with one number looks like: its icon, its tint and whether its number is big. */
const cardLooks: Record<
  Exclude<AboutCardName, 'countries'>,
  { icon: AboutIconName; tint: string; isBig: boolean }
> = {
  members: { icon: 'members', tint: 'bg-card-pink', isBig: false },
  memberWorks: { icon: 'pen', tint: 'bg-card-green', isBig: true },
  languages: { icon: 'languages', tint: 'bg-card-yellow', isBig: false },
  classicAuthors: { icon: 'feather', tint: 'about-sand-card', isBig: false },
  classicWorks: { icon: 'book', tint: 'bg-card-sky', isBig: true },
};

/** The two sizes of a number: works and classic works are the big ones, both the same. */
const numberStyles = {
  regular: 'type-title min-[600px]:type-display',
  big: 'type-display-2 min-[600px]:type-display-hero-m',
};

/** What a card needs. */
interface NumberCardProps {
  icon: AboutIconName;
  count: number;
  label: string;
  language: LandingLanguage;
  /** The card's tint and its width. */
  className: string;
  isBig: boolean;
}

/**
 * One number with its icon and its label.
 *
 * @returns the list item
 */
function NumberCard({ icon, count, label, language, className, isBig }: NumberCardProps) {
  const write = (number: number) => wholeNumberWords(number, language);
  return (
    <li className={`${cardShape} ${className}`}>
      <AboutIcon name={icon} size={32} />
      <p className="m-0 flex flex-col gap-1">
        <CountingNumber
          end={count}
          write={write}
          finalWords={write(count)}
          className={`tabular-nums text-on-card ${isBig ? numberStyles.big : numberStyles.regular}`}
        />{' '}
        <span className={isBig ? 'type-lead text-on-card' : 'type-body text-on-card'}>{label}</span>
      </p>
    </li>
  );
}

/** What the cards need. */
interface NumberCardsProps {
  cards: AboutCard[];
  numbers: AboutNumbersData;
  language: LandingLanguage;
  /** The label with this name, in the page's language. */
  words: (key: string) => string;
}

/**
 * The cards in the agreed order, closed up without a hole.
 *
 * @returns the list
 */
function NumberCards({ cards, numbers, language, words }: NumberCardsProps) {
  return (
    <ul className="m-0 mt-10 grid list-none grid-cols-2 gap-3 p-0 min-[600px]:gap-6 lg:grid-cols-12">
      {cards.map(({ name, columns, isHalf }) => {
        const width = `${isHalf ? '' : 'col-span-2'} ${columnClasses[columns] ?? ''}`;
        // Step 1: the countries are a list, not one number.
        if (name === 'countries') {
          return (
            <li key={name} className={`${cardShape} bg-card-lilac ${width}`}>
              <AboutIcon name="pin" size={32} />
              <AboutCountries
                heading={words(name)}
                countries={numbers.countries}
                language={language}
              />
            </li>
          );
        }
        // Step 2: every other card shows its number.
        const { icon, tint, isBig } = cardLooks[name];
        return (
          <NumberCard
            key={name}
            icon={icon}
            count={numbers[name]}
            label={words(name)}
            language={language}
            className={`${tint} ${width}`}
            isBig={isBig}
          />
        );
      })}
    </ul>
  );
}

/**
 * Renders the section.
 *
 * @param props.language - the language the page shows
 * @returns the section, or nothing without enough numbers
 */
export default function AboutNumbers({ language }: { language: LandingLanguage }) {
  const { t } = useLandingPageTranslation();
  const numbers = useAboutNumbers();
  // Step 1: which cards have something to show; without any there is no section.
  const cards = numbers === null ? [] : aboutNumberCards(numbers);
  if (numbers === null || cards.length === 0) return null;
  // Step 2: the words follow the page's language, as the staff's own words around them do.
  const words = (key: string) => t(`about.numbers.${key}`, { lng: language });
  return (
    <section aria-labelledby="about-numbers" className="flex flex-col">
      <AboutMotionStyles />
      <AboutSectionHeading id="about-numbers" heading={words('heading')} />
      <NumberCards cards={cards} numbers={numbers} language={language} words={words} />
    </section>
  );
}
