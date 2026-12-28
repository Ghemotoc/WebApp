/**
 * AboutNumbers: the live numbers, the last section of the About us page (S1-E5-15; Robert,
 * 22 Dec 2026, 20:58 to 21:07 UTC): members, the countries where most members are, works by
 * members, languages, classic authors and classic works, each on its own card tint, never dark.
 *
 * Not one of the staff's blocks, because its numbers come from the database and nobody types them.
 * While no country has 5 members, the countries' card is gone and the other five close up. When
 * the numbers can't be read, the whole section is left out: never a 0 and never an error.
 * Who shows it: LandingPageScreen, on /c/about only, as a lazy chunk.
 * What it calls: useAboutNumbers, CountingNumber, AboutCountries, AboutMotionStyles (the classic
 * authors' card is a grey box by day and as grey as the others at night) and wholeNumberWords().
 */
import { AboutIcon, type AboutIconName } from '@/components/icons/AboutIcon';
import { wholeNumberWords } from '@/lib/whole-number';
import type { LandingLanguage } from '@/schemas/landingPages';

import type { AboutNumbers as AboutNumbersData } from '../../api/aboutNumbers';
import { useAboutNumbers } from '../../hooks/useAboutNumbers';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

import { AboutCountries } from './AboutCountries';
import { AboutMotionStyles } from './AboutMotionStyles';
import { AboutSectionHeading } from './AboutSectionHeading';
import { CountingNumber } from './CountingNumber';

/** A card's room, corners and the space between its icon and its number, as on the board. */
const cardShape =
  'flex min-h-42 flex-col justify-between gap-6 rounded-card px-4 py-5 text-on-card min-[600px]:min-h-52 min-[600px]:p-6';

/** How wide a card is on large screens (twelve columns), with the countries' card and without. */
const cardWidths = {
  small: { withCountries: 'lg:col-span-4', alone: 'lg:col-span-3' },
  members: { withCountries: 'lg:col-span-4', alone: 'lg:col-span-6' },
  big: { withCountries: 'lg:col-span-8', alone: 'lg:col-span-6' },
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
  isBig?: boolean;
}

/**
 * One number with its icon and its label.
 *
 * @returns the list item
 */
function NumberCard({ icon, count, label, language, className, isBig = false }: NumberCardProps) {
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
  numbers: AboutNumbersData;
  language: LandingLanguage;
  /** The label with this name, in the page's language. */
  words: (key: string) => string;
}

/**
 * The six cards in the agreed order, or five that close up while no country has 5 members.
 *
 * @returns the list
 */
function NumberCards({ numbers, language, words }: NumberCardsProps) {
  const hasCountries = numbers.countries.length > 0;
  const width = (size: keyof typeof cardWidths) =>
    cardWidths[size][hasCountries ? 'withCountries' : 'alone'];
  return (
    <ul className="m-0 mt-10 grid list-none grid-cols-2 gap-3 p-0 min-[600px]:gap-6 lg:grid-cols-12">
      <NumberCard
        icon="members"
        count={numbers.members}
        label={words('members')}
        language={language}
        className={`col-span-2 bg-card-pink ${width('members')}`}
      />
      {hasCountries && (
        <li className={`${cardShape} col-span-2 bg-card-lilac lg:col-span-8`}>
          <AboutIcon name="pin" size={32} />
          <AboutCountries
            heading={words('countries')}
            countries={numbers.countries}
            language={language}
          />
        </li>
      )}
      <NumberCard
        icon="pen"
        count={numbers.memberWorks}
        label={words('memberWorks')}
        language={language}
        className={`col-span-2 bg-card-green ${width('big')}`}
        isBig
      />
      <NumberCard
        icon="languages"
        count={numbers.languages}
        label={words('languages')}
        language={language}
        className={`bg-card-yellow ${width('small')}`}
      />
      <NumberCard
        icon="feather"
        count={numbers.classicAuthors}
        label={words('classicAuthors')}
        language={language}
        className={`about-sand-card ${width('small')}`}
      />
      <NumberCard
        icon="book"
        count={numbers.classicWorks}
        label={words('classicWorks')}
        language={language}
        className={`col-span-2 bg-card-sky ${width('big')}`}
        isBig
      />
    </ul>
  );
}

/**
 * Renders the section.
 *
 * @param props.language - the language the page shows
 * @returns the section, or nothing without numbers
 */
export default function AboutNumbers({ language }: { language: LandingLanguage }) {
  const { t } = useLandingPageTranslation();
  const numbers = useAboutNumbers();
  if (numbers === null) return null;
  // The words follow the page's language, as the staff's own words around them do.
  const words = (key: string) => t(`about.numbers.${key}`, { lng: language });
  return (
    <section aria-labelledby="about-numbers" className="flex flex-col">
      <AboutMotionStyles />
      <AboutSectionHeading id="about-numbers" heading={words('heading')} />
      <NumberCards numbers={numbers} language={language} words={words} />
    </section>
  );
}
