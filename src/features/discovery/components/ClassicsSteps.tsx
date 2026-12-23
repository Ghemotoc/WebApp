/**
 * ClassicsSteps: "How a classic gets here" on the Classics page (NEWLOOK-4e; board A18
 * `.steps3.clsteps`): the lilac box with the heading and three numbered steps (found in a public
 * source, set for reading, credited), centred. Unlike the landing's "Start in 3 steps"
 * (LandingSteps), it has no button. The hero's "How classics are chosen" jumps here.
 * The words say what the classics rules are (docs/decisions.md: author died 1955 or earlier,
 * published before 1931; source and licence credited; hidden in some countries), so they change
 * only with those rules. They don't say that every word was checked: the check of every live
 * classic has not been done yet (S1-E11-88).
 * Who shows it: ClassicsPage. What it calls: nothing outside this file.
 */
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { classicsStepsAnchor } from './ClassicsHero';

/** The three steps, in order; each has a title and a body in the locale files. */
const stepKeys = ['found', 'checked', 'credited'] as const;

/**
 * Renders the box.
 *
 * @returns the section
 */
export function ClassicsSteps() {
  const { t } = useDiscoveryTranslation();
  return (
    <section
      id={classicsStepsAnchor}
      aria-labelledby="classics-steps-heading"
      className="flex scroll-mt-6 flex-col items-center gap-10 rounded-card bg-hero px-6 py-8 text-center min-[1200px]:px-16 min-[1200px]:py-14"
    >
      <h2 id="classics-steps-heading" className="m-0 type-title lg:type-display text-ink-heading">
        {t('classicsPage.steps.heading')}
      </h2>
      <ol className="m-0 grid w-full list-none gap-6 p-0 md:grid-cols-3 md:gap-8">
        {stepKeys.map((key, place) => (
          <li key={key} className="flex flex-col items-center gap-2">
            {/* The number is the list's own order; the circle repeats it for the eye. */}
            <span
              aria-hidden="true"
              className="inline-flex size-14 items-center justify-center rounded-full bg-chip-on font-story type-heading text-chip-on-text"
            >
              {place + 1}
            </span>
            <h3 className="m-0 mt-2 type-subheading text-ink-heading">
              {t(`classicsPage.steps.${key}.title`)}
            </h3>
            <p className="m-0 mx-auto max-w-[36ch] text-ink">
              {t(`classicsPage.steps.${key}.body`)}
            </p>
          </li>
        ))}
      </ol>
    </section>
  );
}
