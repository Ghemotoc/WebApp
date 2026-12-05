/**
 * ComputerOnlyPage: "Apps on the way.", with the link and Copy link (TRIAL-DESKTOP; redrawn in
 * NEWLOOK-2 from board J33 of the website new look, approved by Robert, 4 Dec 2026).
 *
 * Who uses it: DesktopOnlyGate, on a phone or a touch-only tablet while the desktop_only flag is
 * on. It fills the screen on its own, on the lilac of the top bar: the logo, the big heading and
 * its lead line, then a white card, "Open it on a computer", with one line, the link in a field,
 * Copy link as the one main button and "The apps for iPhone, iPad and Android arrive by March
 * 2027". On a computer-wide window the heading and the card sit side by side (480 px card); on a
 * phone, one above the other.
 * What it calls: BrandMark, Button, TextInput and the browser's clipboard.
 * Copy link copies the address the person opened, so they can send it to themselves and open it
 * on a computer at the same page; the field shows the same address to copy by hand.
 */
import { useId, useState } from 'react';

import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';
import { brand } from '@/config/brand';
import { BrandMark } from '@/features/branding/components/BrandMark';

import { useTrialTranslation } from '../registerTrialTranslations';

/** What Copy link last did: nothing yet, copied, or the browser refused. */
type CopyState = 'idle' | 'copied' | 'failed';

/**
 * The card: one line, the link, Copy link and when the apps arrive.
 *
 * @returns the card section
 */
function OpenOnComputerCard() {
  const { t } = useTrialTranslation();
  const linkId = useId();
  const [copyState, setCopyState] = useState<CopyState>('idle');
  // The address the person opened, shown in the field and copied by the button.
  const address = window.location.href;

  /** Copies the page's address; says so, or says to copy it by hand when the browser refuses. */
  async function copyLink() {
    try {
      await navigator.clipboard.writeText(address);
      setCopyState('copied');
    } catch {
      setCopyState('failed');
    }
  }

  return (
    <section
      aria-labelledby="computer-only-card"
      className="flex w-full flex-col gap-4 rounded-card bg-surface-solid p-6 shadow-dialog min-[600px]:p-8"
    >
      <h2 id="computer-only-card" className="m-0 type-title text-ink-heading">
        {t('computerOnly.cardTitle')}
      </h2>
      <p className="m-0 type-body text-ink">
        {t('computerOnly.cardBody', { productName: brand.productName })}
      </p>
      <TextInput id={linkId} label={t('computerOnly.linkLabel')} value={address} readOnly />
      <Button size="hero" className="w-full" onClick={() => void copyLink()}>
        {t('computerOnly.copyLink')}
      </Button>
      {/* Read out when it changes, so a screen reader hears that the link was copied. */}
      <p role="status" className="m-0 type-meta text-ink-muted empty:hidden">
        {copyState === 'copied' && t('computerOnly.copied')}
        {copyState === 'failed' && t('computerOnly.copyFailed')}
      </p>
      <p className="m-0 type-meta text-ink-muted">{t('computerOnly.later')}</p>
    </section>
  );
}

/**
 * The page.
 *
 * @returns the computers-only page
 */
export function ComputerOnlyPage() {
  const { t } = useTrialTranslation();
  return (
    <div className="lilac-page flex min-h-dvh flex-col">
      <title>{t('computerOnly.documentTitle', { productName: brand.productName })}</title>
      <header className="flex min-h-18 items-center px-4 min-[600px]:px-8 min-[1200px]:px-16">
        <BrandMark />
      </header>
      <main className="grid flex-1 items-start gap-8 px-4 pt-8 pb-16 min-[600px]:px-8 min-[1024px]:grid-cols-[minmax(0,560px)_480px] min-[1024px]:justify-center min-[1024px]:gap-16 min-[1024px]:pt-14 min-[1024px]:pb-24">
        <section className="flex min-w-0 flex-col gap-6">
          <h1 className="m-0 type-display text-ink-heading min-[1024px]:type-display-1">
            {t('computerOnly.heading')}
          </h1>
          <p className="m-0 max-w-[460px] type-lead text-ink">{t('computerOnly.lead')}</p>
        </section>
        <OpenOnComputerCard />
      </main>
    </div>
  );
}
