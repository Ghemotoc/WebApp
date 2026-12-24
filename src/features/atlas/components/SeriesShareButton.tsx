/**
 * SeriesShareButton: "Share" on the reader's series page (story PREMIUM-2d).
 *
 * It opens "Share this series": the series page's link with "Copy link" and, on a device with its
 * own share menu, "Share with an app". Nothing is stored or counted (rule 7). The link names the
 * series only; each book's own rules still apply to whoever opens it.
 * Who uses it: SeriesAtGlance (as a small text link since NEWLOOK-5b). What it calls: the sharing feature's SharingModal, ShareLinkRow
 * and shareWithSystem(); the site's address comes from the brand config.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { brand } from '@/config/brand';
import { ShareLinkRow } from '@/features/sharing/components/ShareLinkRow';
import { SharingModal } from '@/features/sharing/components/SharingModal';
import { shareWithSystem } from '@/features/sharing/lib/systemShare';
import { registerSharingTranslations } from '@/features/sharing/registerSharingTranslations';
import { linkInLanguage } from '@/lib/linkLanguage';

import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the button needs. */
export interface SeriesShareButtonProps {
  seriesSlug: string;
  seriesName: string;
  /**
   * "meta" draws the small text link of the series page's left column (board B20 `.slinks`,
   * NEWLOOK-5b); "button" (the default) the quiet button.
   */
  look?: 'button' | 'meta';
}

/**
 * The series page's full link, with the language its preview is worded in (S1-E18-35).
 *
 * @param seriesSlug - the series' address
 * @returns for example "https://example.com/series/the-salt-mine-books"
 */
function seriesShareLink(seriesSlug: string): string {
  const base = brand.siteUrl.replace(/\/+$/, '');
  return linkInLanguage(`${base}/series/${encodeURIComponent(seriesSlug)}`);
}

/** "Share with an app", only where the browser has a share menu. */
function SystemShareButton({ name, link }: { name: string; link: string }) {
  const { t } = useAtlasTranslation();
  if (typeof navigator.share !== 'function') return null;

  /** Opens the device's share menu; a failure leaves the link to copy instead. */
  async function share() {
    try {
      await shareWithSystem(name, link);
    } catch (error) {
      console.warn('The system share sheet failed.', error);
    }
  }

  return (
    <Button variant="secondary" onClick={() => void share()}>
      {t('series.reader.share.withApp')}
    </Button>
  );
}

/**
 * Renders the button and, once pressed, the dialog.
 *
 * @returns the button and the dialog
 */
export function SeriesShareButton({
  seriesSlug,
  seriesName,
  look = 'button',
}: SeriesShareButtonProps) {
  const { t } = useAtlasTranslation();
  const { i18n } = useTranslation();
  // The link row's own words live in the sharing feature.
  registerSharingTranslations(i18n);
  const [isOpen, setIsOpen] = useState(false);
  const link = seriesShareLink(seriesSlug);
  return (
    <>
      <Button
        variant={look === 'meta' ? 'text' : 'secondary'}
        className={look === 'meta' ? 'hit-target h-6 type-meta' : undefined}
        aria-haspopup="dialog"
        aria-label={t('series.reader.share.buttonLabel', { name: seriesName })}
        onClick={() => setIsOpen(true)}
      >
        {t('series.reader.share.button')}
      </Button>
      {isOpen && (
        <SharingModal
          isOpen
          onClose={() => setIsOpen(false)}
          title={t('series.reader.share.title')}
          description={seriesName}
          closeLabel={t('series.reader.share.close')}
        >
          <ShareLinkRow link={link} wasCopied={null} />
          <ButtonRow className="border-t border-border pt-4">
            <Button onClick={() => setIsOpen(false)}>{t('series.reader.share.done')}</Button>
            <SystemShareButton name={seriesName} link={link} />
          </ButtonRow>
        </SharingModal>
      )}
    </>
  );
}
