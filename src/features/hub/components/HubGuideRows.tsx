/**
 * HubGuideRows: "Writing guides" on the Writers' hub (user story 1.3, board A03-WritersHub;
 * GUIDES-5 and HUBMATCH-4).
 *
 * Four writing guides staff picked for the hub (admin site › Guides, "Also show on"), each a title
 * over "Guide · 6 min · <card line>", with "Guides" at the right opening the Guides home. The
 * Help centre's how-to pages never show here: they are site help, not craft (DESIGN, 29 Nov
 * 2026). With no guide picked, the section is left out rather than shown empty.
 * Who shows it: WritersHubPage. What it calls: usePickedGuides and HubRows.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { usePickedGuides } from '@/features/guides/hooks/usePickedGuides';
import { withBrand } from '@/features/website/lib/brandText';

import { useHubTranslation } from '../registerHubTranslations';

import { HubRows } from './HubRows';

/** Four guides, as the board draws. */
const guidesShown = 4;

/**
 * Renders the heading, the Guides link and the guides.
 *
 * @returns the section, or nothing while loading or when no guide is picked
 */
export function HubGuideRows() {
  const { t } = useHubTranslation();
  const picks = usePickedGuides('hub', guidesShown);
  if (!picks.isLoaded || picks.guides.length === 0) return null;
  // Step 1: each guide as a row: its title, then the kind, the minutes and the card line.
  const rows = picks.guides.map((guide) => ({
    key: guide.key,
    title: withBrand(guide.title),
    href: guide.href,
    lang: guide.languageCode,
    facts: [
      { text: t('hub.guides.kind') },
      { text: t('hub.guides.minutesShort', { count: guide.minutes }) },
      ...(guide.summary === '' ? [] : [{ text: withBrand(guide.summary) }]),
    ],
  }));
  return (
    <HubRows
      headingId="hub-guides"
      heading={t('hub.guides.heading')}
      headerAction={
        <Link to={picks.guidesHome} className={buttonClassName({ variant: 'text' })}>
          {t('hub.tools.guidesLink')}
        </Link>
      }
      rows={rows}
    />
  );
}
