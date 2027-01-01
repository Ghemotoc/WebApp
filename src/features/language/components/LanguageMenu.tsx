/**
 * LanguageMenu: the language button and its menu in the new look (bundle NEWLOOK-2; every board's
 * footer and board A02's top bar). It replaces the member footer's drop-down (LanguageSelect stays
 * for the staff footer until NEWLOOK-14).
 *
 * Two places, one menu:
 * - the footer: a small button on the dark band that says only "Language", with the globe and a
 *   chevron, in every language (Robert, 4 Dec 2026, 19:41 UTC); the menu opens upwards;
 * - the visitor's top bar: a quiet button with the language on screen in its own name
 *   ("English"), shortened to its code ("EN") under 1,320 px, its full name kept for screen
 *   readers, with the code (board Q03, the Romanian break test; 1,200 px until S1-E18-59, where
 *   the German bar broke into two lines).
 * The menu lists every interface language staff have opened, each in its own name with a lang
 * attribute (WCAG 3.1.2), the current one ticked (useLanguageOptions, MARKETS-2a).
 * Who uses it: Footer and TopBar's visitor end. What it calls: MenuButton, useInterfaceLanguage
 * (switches the screen and saves the choice) and useLanguageOptions.
 */
import { useTranslation } from 'react-i18next';

import { NavIcon } from '@/components/icons/NavIcon';
import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { MenuButton } from '@/components/ui/MenuButton';

import { useInterfaceLanguage, type LanguageSaveStatus } from '../hooks/useInterfaceLanguage';
import { useLanguageOptions } from '../hooks/useLanguageOptions';

/** What the menu needs. */
export interface LanguageMenuProps {
  /** The footer's small "Language" button, or the top bar's quiet button with the language. */
  placement: 'footer' | 'bar';
}

/**
 * Renders the button and its menu.
 *
 * @param props.placement - footer or bar
 * @returns the language menu button
 */
export function LanguageMenu({ placement }: LanguageMenuProps) {
  const { t } = useTranslation();
  const { language, changeLanguage, saveStatus } = useInterfaceLanguage();
  const options = useLanguageOptions();
  // Step 1: one item per open language, the one on screen ticked.
  const items = options.map((option) => ({
    key: option.value,
    label: option.label,
    lang: option.lang,
    isChecked: option.value === language,
    onSelect: () => void changeLanguage(option.value),
  }));
  const currentName = t(`language.${language}`);
  const languageCode = language.toUpperCase();

  // Where the choice was saved, said once a choice is made (S1-E1-04).
  const saveMessage = (
    <SaveMessage
      saveStatus={saveStatus}
      visibleClassName={placement === 'footer' ? 'text-on-footer' : 'text-ink-muted'}
    />
  );

  // Step 2: the footer's button says only "Language" (its words are its name).
  if (placement === 'footer') {
    return (
      <span className="inline-flex flex-col items-end gap-1">
        <MenuButton
          label={t('language.label')}
          items={items}
          opensUpwards
          align="end"
          triggerClassName={buttonClassName({ variant: 'onFooter', size: 'sm' })}
        >
          <NavIcon name="globe" size={16} />
          {t('language.label')}
          <ChevronDownIcon size={14} aria-hidden="true" />
        </MenuButton>
        {saveMessage}
      </span>
    );
  }
  // Step 3: the top bar's button shows the language; its name says what it is for. The name holds
  // the code too, because somebody who talks to the browser says what the button shows (WCAG 2.5.3).
  // A comma and no brackets, because the accessibility check skips words in brackets.
  return (
    <span className="inline-flex flex-col items-end gap-1">
      <MenuButton
        label={t('language.barLabel', { language: `${currentName}, ${languageCode}` })}
        isLabelTheButtonName
        items={items}
        align="end"
        triggerClassName={buttonClassName(
          { variant: 'secondary', size: 'md' },
          'max-[1100px]:px-3',
        )}
      >
        <span className="max-[1320px]:hidden">{currentName}</span>
        <span className="min-[1320px]:hidden">{languageCode}</span>
      </MenuButton>
      {saveMessage}
    </span>
  );
}

/** The message key for each save result; nothing is said before a choice is made. */
const saveMessageKeys: Record<LanguageSaveStatus, string | null> = {
  idle: null,
  savedToAccount: 'language.savedToAccount',
  keptOnDevice: 'language.keptOnDevice',
};

/**
 * Where the choice was saved. Always in the page, so screen readers announce the message when it
 * appears. A success is announced only; a failure is also shown, because the person may want to
 * try again.
 *
 * @param props.saveStatus - the last save's result
 * @param props.visibleClassName - the words' colour where the failure shows
 * @returns the status line
 */
function SaveMessage({
  saveStatus,
  visibleClassName,
}: {
  saveStatus: LanguageSaveStatus;
  visibleClassName: string;
}) {
  const { t } = useTranslation();
  const messageKey = saveMessageKeys[saveStatus];
  return (
    <span
      role="status"
      className={
        saveStatus === 'keptOnDevice' ? `max-w-60 type-meta ${visibleClassName}` : 'sr-only'
      }
    >
      {messageKey === null ? '' : t(messageKey)}
    </span>
  );
}
