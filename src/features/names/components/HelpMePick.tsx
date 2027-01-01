/**
 * HelpMePick: the yellow box that asks what somebody is looking for, and then picks a name
 * (S1-E3-28; Robert, 31 Dec 2026, 23:42 UTC: "I really enjoy the wizard that you had there").
 *
 * One question at a time, in the same box. The question is the heading and takes the focus. "Back"
 * goes one step back, "Start again" begins again, and "Surprise me" gives another name with the
 * same answers. "What's missing?", a first or a last name, is the first question once last names are
 * on the site (S1-E3-34); the box then asks for that kind, whatever the page shows.
 * Who shows it: NamesPage. What it calls: HelpSteps, and the other kind's languages when needed.
 */
import { useState } from 'react';

import { buttonClassName } from '@/components/ui/buttonStyles';
import type { NamesKind } from '@/lib/characterNames';

import type { ListedLanguage } from '../api/characterNames';
import { useNamesPage } from '../hooks/useCharacterNames';
import { NamesKindContext, useNamesKind } from '../hooks/useNamesKind';
import { useNamesTranslation } from '../registerNamesTranslations';

import { HelpQuestion } from './HelpQuestion';
import { HelpSteps } from './HelpSteps';

/** What the box needs. */
interface HelpMePickProps {
  /** The languages of the page's own kind. */
  languages: ListedLanguage[];
  hasLastNames: boolean;
}

/**
 * "What's missing?", and then the other steps for the kind somebody picked.
 *
 * @param props.languages - the languages of the page's own kind
 * @returns the step on show
 */
function StepsWithKind({ languages }: { languages: ListedLanguage[] }) {
  const { t } = useNamesTranslation();
  const pageKind = useNamesKind();
  const [picked, setPicked] = useState<NamesKind | null>(null);
  // The first question takes the focus only when somebody comes back to it.
  const [hasStarted, setHasStarted] = useState(false);
  const isOtherKind = picked !== null && picked !== pageKind;
  const other = useNamesPage(null, { kind: picked ?? pageKind, isNeeded: isOtherKind });
  const pick = (kind: NamesKind) => {
    setHasStarted(true);
    setPicked(kind);
  };
  if (picked !== null) {
    return (
      <NamesKindContext value={picked}>
        {/* Until the other kind's languages are here, "Any language" already works. */}
        <HelpSteps
          languages={isOtherKind ? (other.data?.languages ?? []) : languages}
          onFirstQuestion={() => setPicked(null)}
        />
      </NamesKindContext>
    );
  }
  return (
    <HelpQuestion step={1} steps={3} question={t('helper.missing')} takesFocus={hasStarted}>
      <div className="mt-3 grid grid-cols-[minmax(0,1fr)] gap-3 sm:mt-5 sm:grid-cols-2">
        <button
          type="button"
          onClick={() => pick('first')}
          className={buttonClassName({ variant: 'secondary' }, 'h-12')}
        >
          {t('helper.missingFirst')}
        </button>
        <button
          type="button"
          onClick={() => pick('last')}
          className={buttonClassName({ variant: 'secondary' }, 'h-12')}
        >
          {t('helper.missingLast')}
        </button>
      </div>
    </HelpQuestion>
  );
}

/**
 * Renders the box.
 *
 * @returns the section with the step on show
 */
export function HelpMePick({ languages, hasLastNames }: HelpMePickProps) {
  const { t } = useNamesTranslation();
  return (
    <section
      aria-labelledby="names-help"
      className="grid grid-cols-[minmax(0,1fr)] gap-3 rounded-card bg-card-yellow px-4 py-6 sm:gap-8 sm:p-10 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.6fr)] lg:gap-16 lg:px-16 lg:py-12"
    >
      <h2 id="names-help" className="m-0 type-h2 text-on-card sm:type-title">
        {t('helper.title')}
      </h2>
      {hasLastNames ? <StepsWithKind languages={languages} /> : <HelpSteps languages={languages} />}
    </section>
  );
}
