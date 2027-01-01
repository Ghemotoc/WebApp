/**
 * AboutCountries: "Where most members are", the list inside the About us page's numbers
 * (S1-E5-15): each country with its flag, its name, a bar and its number of members.
 *
 * The bar is drawn against the first country, which has the most members, and is never narrower than
 * it is tall, so a small country has a dot and not a thin line. Flag and bar are for the
 * eyes only: a screen reader reads the name and the number. Columns line up over the whole list
 * (subgrid), and a long name wraps instead of pushing the number out.
 * Who draws it: AboutNumbers. What it calls: countryName() and our own flags (lib/anthemFlags.ts).
 */
import { countryName } from '@/features/discovery/lib/countryNames';
import { anthemFlagAddress, hasAnthemFlag } from '@/lib/anthemFlags';
import { wholeNumberWords } from '@/lib/whole-number';
import type { LandingLanguage } from '@/schemas/landingPages';

import type { AboutCountry } from '../../api/aboutNumbers';

/** What the list needs. */
interface AboutCountriesProps {
  heading: string;
  /** The largest first, at least one. */
  countries: AboutCountry[];
  language: LandingLanguage;
}

/**
 * A country's flag, or its empty place when we hold no flag file for it.
 *
 * @returns the picture, for the eyes only
 */
function CountryFlag({ code }: { code: string }) {
  const place = 'anthem-line-flag h-4 w-6 object-cover';
  if (!hasAnthemFlag(code)) return <span className="h-4 w-6 flex-none" />;
  return <img src={anthemFlagAddress(code)} alt="" width={24} height={16} className={place} />;
}

/**
 * Renders the heading and the list.
 *
 * @returns the part
 */
export function AboutCountries({ heading, countries, language }: AboutCountriesProps) {
  const mostMembers = countries[0]?.members ?? 1;
  return (
    <div className="flex flex-col gap-3">
      <h3 className="m-0 type-subheading text-on-card">{heading}</h3>
      <ol className="m-0 grid list-none grid-cols-[fit-content(60%)_minmax(0,1fr)_auto] gap-x-3 gap-y-2 p-0">
        {countries.map(({ code, members }) => (
          <li key={code} className="col-span-3 grid grid-cols-subgrid items-center">
            <span className="flex items-center gap-2 type-body text-on-card">
              <CountryFlag code={code} />
              {countryName(code, language)}
            </span>{' '}
            <span aria-hidden="true" className="h-3">
              <span
                className="block h-full min-w-3 rounded-full bg-accent"
                style={{ width: `${String((members / mostMembers) * 100)}%` }}
              />
            </span>
            <span className="text-right type-label tabular-nums text-on-card">
              {wholeNumberWords(members, language)}
            </span>
          </li>
        ))}
      </ol>
    </div>
  );
}
