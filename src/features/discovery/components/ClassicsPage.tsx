/**
 * ClassicsPage: the Classics page at /classics (NEWLOOK-4e; board A18 of the website new look,
 * approved by Robert on 4 Dec 2026, 19:39 UTC).
 *
 * Who shows it: the router, at /classics; the top bar's Read menu and the footer's "Classics".
 * The full list of every classic, with filters, stays at /discover/all/classics (each shelf's
 * View opens it with that shelf's filters).
 * Layout, top to bottom:
 * - ClassicsHero: the lilac band with the title, the count, the link to the steps and the
 *   passage (S1-E20-01);
 * - ClassicsShelves: the language chips (kept in ?language=, so a shared address opens on the
 *   same shelves) and four shelves of six covers, with the wide ad slot after the second;
 * - ClassicsSteps: "How a classic gets here", 72 px lower;
 * - ClassicsEndMark: "That's every shelf".
 * Nothing on the page is chosen from what the reader has read (no personalised feed in Stage 1).
 * What it calls: those four parts.
 */
import { useSearchParams } from 'react-router';

import { PageContainer } from '@/components/ui/PageContainer';
import { brand } from '@/config/brand';

import { classicsLanguageFrom, type ClassicsLanguageChoice } from '../lib/classicsLanguage';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { ClassicsEndMark } from './ClassicsEndMark';
import { ClassicsHero } from './ClassicsHero';
import { ClassicsShelves } from './ClassicsShelves';
import { ClassicsSteps } from './ClassicsSteps';

/**
 * Renders the page.
 *
 * @returns the Classics page
 */
export function ClassicsPage() {
  const { t, i18n } = useDiscoveryTranslation();
  const [searchParams, setSearchParams] = useSearchParams();
  const interfaceLanguage = i18n.resolvedLanguage ?? i18n.language;
  // Step 1: the chip pressed now, from the address or the interface language.
  const choice = classicsLanguageFrom(searchParams.get('language'), interfaceLanguage);
  // Step 2: a new chip goes into the address without a new history entry for each press.
  const choose = (next: ClassicsLanguageChoice) => {
    const nextParams = new URLSearchParams(searchParams);
    nextParams.set('language', next);
    setSearchParams(nextParams, { replace: true });
  };
  // World quotes a classic in the interface language; the other chips in their own.
  const passageLanguage = choice === 'world' ? interfaceLanguage : choice;
  return (
    <>
      <title>{t('classicsPage.documentTitle', { productName: brand.productName })}</title>
      <ClassicsHero passageLanguage={passageLanguage} />
      <PageContainer className="tmc-rise pt-8">
        <ClassicsShelves choice={choice} onChoose={choose} />
      </PageContainer>
      <PageContainer className="pt-18">
        <ClassicsSteps />
      </PageContainer>
      <PageContainer className="pt-8 pb-16">
        <ClassicsEndMark />
      </PageContainer>
    </>
  );
}
