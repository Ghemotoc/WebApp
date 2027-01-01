/**
 * DesignPage: every colour, font and component on one page, to compare with the boards
 * (story S1-E1-03).
 *
 * Who shows it: the router, at /design, only in development and on staging builds with
 * VITE_SHOW_DESIGN_PAGE=true (decided 17 Oct 2026); it is loaded lazily, so production never
 * carries it. Search engines are asked not to index it.
 * What it calls: each section component in ./components, which use the components in
 * src/components/ui. Its text is in src/locales/<language>/design.json.
 */
import { useTranslation } from 'react-i18next';

import { Eyebrow } from '@/components/ui/Eyebrow';
import { PageContainer } from '@/components/ui/PageContainer';

import { AdSection } from './components/AdSection';
import { ButtonSection } from './components/ButtonSection';
import { CalmSection } from './components/CalmSection';
import { CardSection } from './components/CardSection';
import { ColourSection } from './components/ColourSection';
import { FormSection } from './components/FormSection';
import { NoticeSection } from './components/NoticeSection';
import { PillSection } from './components/PillSection';
import { ReportSection } from './components/ReportSection';
import { ShelfSection } from './components/ShelfSection';
import { ShellSection } from './components/ShellSection';
import { ThreeCardsSection } from './components/ThreeCardsSection';
import { TypeSection } from './components/TypeSection';
import { registerDesignTranslations } from './registerDesignTranslations';

/**
 * Renders the design system page.
 *
 * @returns the page
 */
export function DesignPage() {
  const { i18n } = useTranslation();
  // Make the page's own text available before anything below asks for it.
  registerDesignTranslations(i18n);
  const { t } = useTranslation('design');

  return (
    <PageContainer className="pt-12 pb-6">
      <title>{t('page.documentTitle')}</title>
      <meta name="robots" content="noindex" />
      <header className="tmc-rise flex flex-col gap-4">
        <Eyebrow>{t('page.eyebrow')}</Eyebrow>
        <h1 className="m-0 type-title lg:type-display">{t('page.title')}</h1>
        <p className="m-0 max-w-[720px] type-long leading-[1.6] text-ink-muted">
          {t('page.intro')}
        </p>
      </header>
      <ColourSection />
      <TypeSection />
      <ButtonSection />
      <FormSection />
      <PillSection />
      <CardSection />
      {/* The three kinds of card and their states (S1-E20-08a). */}
      <ThreeCardsSection />
      <ShelfSection />
      <CalmSection />
      <NoticeSection />
      {/* The shared Report button and dialog (S1-E10-01). */}
      <ReportSection />
      <AdSection />
      <ShellSection />
    </PageContainer>
  );
}
