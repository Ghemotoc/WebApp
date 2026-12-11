/**
 * titleLimit: when a story or chapter title has reached its limit, and the hint a TextInput title
 * field shows then (TITLES-1; Robert, 11 Dec 2026: titles up to 200 characters with spaces, no
 * counter, a line only once the field is full).
 * Who uses it: TitleLimitLine and every title field drawn with TextInput (new story, story
 * settings, add a language, edition details, the translation editor).
 * What it calls: i18next (common:titleLimit).
 */
import { useTranslation } from 'react-i18next';

/**
 * Says whether a title has reached its limit.
 *
 * @param value - the title as typed
 * @param maximum - the field's limit in characters
 * @returns true once the title is as long as the field allows
 */
export function isAtTitleLimit(value: string, maximum: number): boolean {
  return value.length >= maximum;
}

/**
 * The hint for a TextInput title field: "Titles can be up to 200 characters." once the title is
 * full, nothing before (the field's maxLength already stops typing and cuts a paste).
 *
 * @param value - the title as typed
 * @param maximum - the field's limit in characters
 * @returns the line, or undefined while the title is shorter
 */
export function useTitleLimitHint(value: string, maximum: number): string | undefined {
  const { t } = useTranslation('common');
  return isAtTitleLimit(value, maximum) ? t('titleLimit', { max: maximum }) : undefined;
}
