/**
 * LanguageOpeningNeeds: what a language of the site still lacks before it can open, and the switch
 * that records that staff checked its report texts (story S1-E18-04).
 *
 * The database refuses to open a language while anything is on this list
 * (admin_set_language_status()); the list says so before anyone tries.
 * Who shows it: LanguagesList, under each interface language except English and Romanian.
 * What it calls: the change() of useMarketsAdmin.
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';

import { countryName } from '@/features/safety/lib/countries';
import { errorShownByHook } from '@/lib/errorShownByHook';

import type { LanguageOpeningCheck, LanguageRow } from '../api/marketsAdmin';
import type { MarketsAdminState } from '../hooks/useMarketsAdmin';

import { SwitchButton } from './SwitchButton';

/**
 * The missing things in words, in the order staff work through them.
 *
 * @returns one line per missing thing, an empty list when nothing is missing
 */
function missingLines(
  check: LanguageOpeningCheck,
  moderators: number,
  t: TFunction<'settings'>,
  pageLanguage: string,
): string[] {
  const lines = check.missingWordLists.map((list) => t(`markets.needs.wordLists.${list}`));
  if (check.countriesWithoutHelp.length > 0) {
    const countries = check.countriesWithoutHelp.map((code) => countryName(code, pageLanguage));
    lines.push(t('markets.needs.helpNumbers', { countries: countries.join(', ') }));
  }
  if (check.missingNames > 0) lines.push(t('markets.needs.names', { count: check.missingNames }));
  if (moderators === 0) lines.push(t('markets.needs.moderator'));
  if (!check.areReportTextsChecked) lines.push(t('markets.needs.reportTexts'));
  return lines;
}

/** What the block needs. */
interface LanguageOpeningNeedsProps {
  language: LanguageRow;
  check: LanguageOpeningCheck;
  /** The language's name in the page's language, for the switch's accessible name. */
  name: string;
  state: MarketsAdminState;
}

/**
 * Renders the block.
 *
 * @returns the list of what is missing (or a line that nothing is) and the switch
 */
export function LanguageOpeningNeeds({ language, check, name, state }: LanguageOpeningNeedsProps) {
  const { t, i18n } = useTranslation('settings');
  const lines = missingLines(check, language.moderators, t, i18n.language);
  const hintId = `report-texts-${check.code}-hint`;
  return (
    <div className="flex flex-col gap-3 border-t border-border pt-3">
      {/* What is missing. An open language with nothing missing needs no line. */}
      {lines.length > 0 && (
        <>
          <p className="m-0 type-label text-ink-heading">{t('markets.needs.heading')}</p>
          <ul className="m-0 flex flex-col gap-1 pl-5 type-body text-ink-muted">
            {lines.map((line) => (
              <li key={line}>{line}</li>
            ))}
          </ul>
        </>
      )}
      {lines.length === 0 && language.status !== 'open' && (
        <p className="m-0 type-body text-ink-muted">{t('markets.needs.nothing')}</p>
      )}
      {/* The check a person makes: the texts of a report, from the form to the appeal. */}
      <div className="flex items-center justify-between gap-4">
        <div className="flex min-w-0 flex-col gap-1">
          <span className="type-label text-ink-heading">{t('markets.reportTexts.label')}</span>
          <p id={hintId} className="m-0 type-meta text-ink-muted">
            {t('markets.reportTexts.hint')}
          </p>
        </div>
        <SwitchButton
          label={t('markets.reportTexts.labelFor', { name })}
          isOn={check.areReportTextsChecked}
          stateWord={t(check.areReportTextsChecked ? 'flags.on' : 'flags.off')}
          isDisabled={state.isChanging || language.status === 'open'}
          describedBy={hintId}
          onToggle={() =>
            void state
              .change({
                kind: 'reportTexts',
                code: check.code,
                isChecked: !check.areReportTextsChecked,
              })
              .catch(errorShownByHook)
          }
        />
      </div>
    </div>
  );
}
