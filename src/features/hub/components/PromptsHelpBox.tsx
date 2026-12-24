/**
 * PromptsHelpBox: "Help with writing", the box beside the prompts on /prompts (S1-E11-107; board
 * "Prompts page (proposed)"): the 7-day learning path and the writing guides, a line each.
 *
 * Who shows it: PromptsPage, in the side column from 1200 px and under the prompts below that.
 * What it calls: HubRows, the hub's one way to list things.
 */
import { useHubTranslation } from '../registerHubTranslations';

import { HubRows } from './HubRows';

/**
 * Renders the box.
 *
 * @returns the titled box with its two links
 */
export function PromptsHelpBox() {
  const { t } = useHubTranslation();
  return (
    <HubRows
      headingId="prompts-help"
      heading={t('promptsPage.helpHeading')}
      size="side"
      rows={[
        {
          key: 'path',
          title: t('hub.path.heading'),
          href: '/hub/path',
          facts: [{ text: t('promptsPage.pathLine') }],
        },
        {
          key: 'guides',
          title: t('hub.guides.heading'),
          href: '/guides',
          facts: [{ text: t('promptsPage.guidesLine') }],
        },
      ]}
    />
  );
}
