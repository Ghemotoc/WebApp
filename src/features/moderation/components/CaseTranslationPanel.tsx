/**
 * CaseTranslationPanel: "Translate" on a case page, and the original with its English and Romanian
 * translations side by side (story S1-E18-04, part 2).
 *
 * Nothing is translated until the moderator presses the button. Both translations come from the
 * original, which stays on the page, and the panel says that a machine made them. When the service
 * doesn't answer, it says so: the case can still be decided. The panel is hidden while the switch
 * case_translation is off, and on a case about children's safety until that has its own switch.
 * Words are plain text, never HTML or Markdown. Staff screen: plain components.
 * Who shows it: CasePage, in "Reported content". What it needs: useCaseTranslation().
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import type { TranslatedText } from '@/schemas/translateCase';

import type { CaseTranslation } from '../hooks/useCaseTranslation';

/**
 * One version of a text under its name.
 *
 * @param props.name - "Original", "English" or "Romanian"
 * @param props.words - the text
 * @param props.language - the language, so a screen reader reads it right; unknown for the original
 * @returns the block
 */
function Version({ name, words, language }: { name: string; words: string; language?: string }) {
  return (
    <div className="flex min-w-0 flex-col gap-1">
      <p className="m-0 type-meta font-semibold text-ink-heading">{name}</p>
      <p
        lang={language}
        dir="auto"
        className="m-0 max-w-none type-body break-words whitespace-pre-line text-ink"
      >
        {words}
      </p>
    </div>
  );
}

/**
 * One text of the case with its three versions.
 *
 * @returns a list item
 */
function TranslatedItem({ text }: { text: TranslatedText }) {
  const { t } = useTranslation('moderation');
  // Of a private chat, only one message is the reported one.
  const isReportedMessage = text.kind === 'message' && text.isReported;
  return (
    <li className="flex flex-col gap-3 rounded-card border border-border bg-paper p-4">
      <p className="m-0 type-body font-semibold text-ink-heading">
        {t(
          isReportedMessage
            ? 'translation.kinds.reportedMessage'
            : `translation.kinds.${text.kind}`,
        )}
      </p>
      <div className="grid gap-4 lg:grid-cols-3">
        <Version name={t('translation.original')} words={text.original} />
        <Version name={t('translation.english')} words={text.en} language="en" />
        <Version name={t('translation.romanian')} words={text.ro} language="ro" />
      </div>
      {text.isCut && <p className="m-0 type-meta text-ink-muted">{t('translation.cut')}</p>}
    </li>
  );
}

/**
 * Renders the panel.
 *
 * @param props.translation - the case's translation, from useCaseTranslation()
 * @returns the panel, or null when this case can't be translated
 */
export function CaseTranslationPanel({ translation }: { translation: CaseTranslation }) {
  const { t } = useTranslation('moderation');
  const { state, texts, failure, isTranslating } = translation;
  if (translation.hasStateFailed) {
    return <Notice tone="error">{t('translation.stateFailed')}</Notice>;
  }
  if (state?.isOffered !== true) return null;
  return (
    <section
      aria-labelledby="case-translation-heading"
      className="flex flex-col gap-4 rounded-card border border-border bg-surface p-4"
    >
      <h2 id="case-translation-heading" className="m-0 type-subheading text-ink-heading">
        {t('translation.heading')}
      </h2>
      <p className="m-0 text-ink-muted">{t('translation.hint')}</p>
      <div>
        <Button variant="secondary" onClick={translation.translate} disabled={isTranslating}>
          {t(isTranslating ? 'translation.translating' : 'translation.translate')}
        </Button>
      </div>
      {failure !== null && <Notice tone="error">{t(`translation.failures.${failure}`)}</Notice>}
      {texts !== null && (
        <>
          <Notice tone="info">{t('translation.machine')}</Notice>
          <ul
            aria-label={t('translation.heading')}
            className="m-0 flex list-none flex-col gap-3 p-0"
          >
            {texts.map((text, place) => (
              <TranslatedItem key={place} text={text} />
            ))}
          </ul>
        </>
      )}
    </section>
  );
}
