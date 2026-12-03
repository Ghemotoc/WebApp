/**
 * GuideMissing: what a Guides page shows when its read failed or its address leads nowhere (story
 * GUIDES-2).
 *
 * A failed read says so plainly (website.readFailed, as Help). An address with no live guide, area
 * or author says it isn't here, with a link back to the Guides home; the server marks that address
 * noindex (server/guide-head.ts).
 * Who shows it: GuideAreaPage, GuidePage and GuideAuthorPage. What it calls: Notice and WebsiteLink.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';

import { guidesHomePath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/**
 * Renders the notice or the "not here" message.
 *
 * @param props.readFailed - true when the guides couldn't be read at all
 * @returns the message
 */
export function GuideMissing({ readFailed }: { readFailed: boolean }) {
  const { t: tCommon } = useTranslation();
  const { t } = useGuidesTranslation();
  if (readFailed) return <Notice tone="error">{tCommon('website.readFailed')}</Notice>;
  return (
    <div className="flex flex-col items-start gap-3">
      <h1 className="m-0 font-heading type-title font-bold text-ink-heading">
        {t('guides.notFoundHeading')}
      </h1>
      <p className="m-0 type-body text-ink-muted">{t('guides.notFound')}</p>
      <WebsiteLink
        to={guidesHomePath}
        className="inline-flex min-h-6 items-center text-link underline underline-offset-3"
      >
        {t('guides.back')}
      </WebsiteLink>
    </div>
  );
}
