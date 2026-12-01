/**
 * HubGuideRows: "Writing guides" on the Writers' hub (user story 1.3, board A03-WritersHub).
 *
 * The board lists writing-craft guides here. Those arrive with HUBMATCH-4; until then the
 * section keeps its heading, "Guides" at the right (opens /resources) and one quiet line,
 * "Writing guides are coming soon." The Help centre's how-to pages ("Block someone" and the
 * like) no longer show here: they are site help, not craft (DESIGN, 29 Nov 2026; HUBMATCH-5's
 * empty line).
 * Who shows it: WritersHubPage. What it calls: HubRows.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';

import { useHubTranslation } from '../registerHubTranslations';

import { HubRows } from './HubRows';

/**
 * Renders the heading, the Guides link and the quiet line.
 *
 * @returns the section
 */
export function HubGuideRows() {
  const { t } = useHubTranslation();
  return (
    <HubRows
      headingId="hub-guides"
      heading={t('hub.guides.heading')}
      headerAction={
        <Link to="/resources" className={buttonClassName({ variant: 'text' })}>
          {t('hub.tools.guidesLink')}
        </Link>
      }
      rows={[]}
      footer={<p className="m-0 type-body text-ink-muted">{t('hub.guides.comingSoon')}</p>}
    />
  );
}
