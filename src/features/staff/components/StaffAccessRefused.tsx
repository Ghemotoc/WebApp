/**
 * StaffAccessRefused: what a signed-in member sees at any /staff address (story S1-E11-01).
 *
 * Who shows it: StaffLayout, instead of the staff frame, when the signed-in person holds no staff
 * role. The server has already refused everything on its own (architecture 1.8.1); this page only
 * says so in plain words and offers the way back. A visitor who isn't signed in goes to the staff
 * sign-in page instead (/staff/sign-in, board S13, NEWLOOK-14), which took over the Google button
 * this page had since S1-E2-07c.
 * What it calls: nothing but the staff locale and the router's Link.
 * Plain components, no doodles (CLAUDE.md, Designs: staff screens).
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Eyebrow } from '@/components/ui/Eyebrow';
import { PageContainer } from '@/components/ui/PageContainer';

/**
 * Renders the refusal page.
 *
 * @returns the page
 */
export function StaffAccessRefused() {
  const { t } = useTranslation('staff');
  return (
    <div className="min-h-dvh bg-paper text-ink">
      <main id="main" tabIndex={-1} className="focus:outline-none">
        <PageContainer className="flex max-w-[720px] flex-col gap-4 pt-16 pb-12">
          <title>{t('refused.documentTitle')}</title>
          <Eyebrow>{t('shell.eyebrow')}</Eyebrow>
          <h1 className="m-0 type-title text-ink-heading">{t('refused.heading')}</h1>
          <p className="m-0 text-ink-muted">{t('refused.not_staff')}</p>
          <p className="m-0">
            <Link to="/" className="font-semibold text-link underline">
              {t('refused.goHome')}
            </Link>
          </p>
        </PageContainer>
      </main>
    </div>
  );
}
