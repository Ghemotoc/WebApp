/**
 * HubCampaignPrompt: the campaign prompt on the Writers' hub, in a smaller box under the prompt of
 * the week (S1-E11-104; Robert, 24 Dec 2026, 13:05 and 13:06 UTC: one campaign every two months,
 * beside the weekly prompts).
 *
 * The small line with the last day ("Campaign · until 28 February"), the prompt in the reader's
 * language, how many writers started a story from it, then "Write from this prompt" as a quiet
 * button (the page's one main button stays with the weekly prompt) and a link to the campaign's
 * page while that page is live.
 * It shows only while a campaign runs, with or without a weekly prompt above it.
 * Who shows it: WritersHubPage. What it calls: useHubPrompts → hub_writing_prompts().
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';

import { useHubPrompts } from '../hooks/useHubPrompts';
import { formatLastDay } from '../lib/hubDates';
import { useHubTranslation } from '../registerHubTranslations';

/**
 * Renders the box.
 *
 * @returns the box, or nothing while no campaign runs or the prompts can't be read (the weekly
 *   block above says so then)
 */
export function HubCampaignPrompt() {
  const { t, i18n } = useHubTranslation();
  const { campaign } = useHubPrompts();
  if (campaign === null) return null;
  return (
    <section
      aria-labelledby="hub-campaign-prompt"
      className="box-surface flex flex-col gap-2 rounded-card p-6 lg:p-8"
    >
      {/* Step 1: the small line, which names the section and the last day. */}
      <h2 id="hub-campaign-prompt" className="eyebrow m-0">
        {t('hub.campaign.until', { date: formatLastDay(campaign.endsOn, i18n.language) })}
      </h2>
      {/* Step 2: the prompt, a size smaller than the weekly one. */}
      <blockquote className="m-0">
        <p
          lang={campaign.wordsLanguage}
          className="m-0 font-story type-subheading font-normal break-words text-ink-heading"
        >
          {campaign.words}
        </p>
      </blockquote>
      {/* From the first writer, so a new campaign never reads "0 writers". */}
      {campaign.writerCount > 0 && (
        <p className="m-0 type-meta text-ink-muted">
          {t('hub.prompt.tried', { count: campaign.writerCount })}
        </p>
      )}
      <div className="mt-2 flex flex-wrap items-center gap-x-6 gap-y-3">
        <Link
          to={`/write/new?prompt=${campaign.promptId}`}
          className={buttonClassName({ variant: 'secondary' })}
        >
          <ActionIcon name="pen" size={20} />
          {t('hub.prompt.write')}
        </Link>
        {campaign.campaignSlug !== null && (
          <Link
            to={`/c/${campaign.campaignSlug}`}
            className="inline-flex min-h-6 items-center type-label text-link underline"
          >
            {t('hub.campaign.openPage')}
          </Link>
        )}
      </div>
    </section>
  );
}
