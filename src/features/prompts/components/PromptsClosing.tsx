/**
 * PromptsClosing: the last band of /prompts and of the pages for a kind or a topic, with the page's
 * one main button (S1-E11-129). A visitor is asked to join only when they press it.
 *
 * Who shows it: PromptLibraryPage and PromptListPage. What it calls: ClosingBand.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { ClosingBand } from '@/features/website/components/landing/ClosingBand';
import type { WritingKind } from '@/lib/promptLibrary';

import { usePromptsTranslation } from '../registerPromptsTranslations';

/**
 * Renders the band.
 *
 * @param props.kind - what the page's prompts are for, which the button names
 * @returns the section
 */
export function PromptsClosing({ kind }: { kind: WritingKind }) {
  const { t } = usePromptsTranslation();
  return (
    <ClosingBand
      heading={t('closing.title')}
      line={<p className="m-0 type-lead text-on-card">{t('closing.body')}</p>}
      buttons={
        <Link to="/write/new" className={buttonClassName()}>
          {t(`start.${kind}`)}
        </Link>
      }
      picture="fluff"
      tintClass="bg-card-lilac"
    />
  );
}
