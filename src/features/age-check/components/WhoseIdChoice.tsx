/**
 * WhoseIdChoice: "Whose ID" on the proof page (DIDIT-1b; boards H20 and H20b): the member's own
 * document, or a parent's or guardian's, each with its line. Two real radio buttons, so the choice
 * shows by its dot, never by colour alone (WCAG 1.4.1).
 *
 * Who shows it: AgeProofPage. What it calls: onChange with the choice; the page swaps the form.
 */
import { choiceRowClassName } from '@/components/ui/choiceRowStyles';

import { useAgeProofTranslation } from '../registerAgeProofTranslations';

/** Whose document goes to the check. */
export type ProofRoute = 'own' | 'guardian';

/** The two choices, in the board's order. */
const routes: ProofRoute[] = ['own', 'guardian'];

/** What the choice needs. */
export interface WhoseIdChoiceProps {
  value: ProofRoute;
  onChange: (route: ProofRoute) => void;
}

/**
 * Renders the two choices.
 *
 * @returns the radio group
 */
export function WhoseIdChoice({ value, onChange }: WhoseIdChoiceProps) {
  const { t } = useAgeProofTranslation();
  return (
    <fieldset className="m-0 flex flex-col gap-3 border-0 p-0">
      <legend className="mb-2 type-label font-semibold text-ink-heading">
        {t('whose.legend')}
      </legend>
      {routes.map((route) => (
        <label
          key={route}
          htmlFor={`proof-route-${route}`}
          className={`${choiceRowClassName} items-start`}
        >
          <input
            id={`proof-route-${route}`}
            type="radio"
            name="proof-route"
            value={route}
            checked={value === route}
            className="mt-1 size-5 shrink-0 cursor-pointer accent-(--link)"
            onChange={() => onChange(route)}
          />
          <span className="flex flex-col">
            {t(`whose.${route}`)}
            <span className="type-meta font-normal text-ink-muted">{t(`whose.${route}Line`)}</span>
          </span>
        </label>
      ))}
    </fieldset>
  );
}
