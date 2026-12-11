/**
 * TitleLimitLine: the quiet line "Titles can be up to 200 characters." under a story or chapter
 * title field, shown only once the title has reached its limit (TITLES-1; Robert, 11 Dec 2026:
 * no counter, the field stops at the limit and only then says why).
 *
 * The field's own maxLength stops typing and cuts a paste at the limit, so this line only
 * explains what happened. It sits in a polite live region, so a screen reader hears it at the
 * moment the field stops taking letters; the field also names it with aria-describedby.
 * Who uses it: the title fields drawn by hand (the chapter editor, Rename chapter, translations).
 * Fields drawn with TextInput pass useTitleLimitHint() as their hint instead (titleLimit.ts).
 * What it calls: isAtTitleLimit() and i18next (common:titleLimit).
 */
import { useTranslation } from 'react-i18next';
import { isAtTitleLimit } from '@/components/ui/titleLimit';

/** What the line needs. */
export interface TitleLimitLineProps {
  /** The id the field's aria-describedby names. */
  id: string;
  /** The title as typed. */
  value: string;
  /** The field's limit in characters. */
  maximum: number;
}

/**
 * Renders the live region, with the line inside it only at the limit.
 *
 * @returns the polite live region (empty while the title is shorter)
 */
export function TitleLimitLine({ id, value, maximum }: TitleLimitLineProps) {
  const { t } = useTranslation('common');
  // The region stays on the page so the line is announced when it appears.
  return (
    <p id={id} aria-live="polite" className="m-0 basis-full type-meta text-ink-muted empty:hidden">
      {isAtTitleLimit(value, maximum) ? t('titleLimit', { max: maximum }) : null}
    </p>
  );
}
