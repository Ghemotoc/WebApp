/**
 * NoPreviewNotice: what a visitor who isn't logged in sees on a 16+ story or chapter
 * (story S1-E4-04; board 3.8, "Other state · rated 16+ or 18+"). Since CALM-9m (Robert,
 * 23 Nov 2026, 09:04 UTC) an 18+ story's page opens for visitors and its chapters ask
 * "I'm 18 or over" instead (AdultQuestionNotice), and since INDEX-16 (Robert, 16 Dec 2026,
 * 18:10 UTC) a 16+ story's do too, so the database no longer gives a visitor a hidden story.
 * The notice stays as a safe fallback if a read answers nothing while the preview says hidden.
 *
 * The rule: signed-out visitors count as under 16 (decided 23 Oct 2026, Q6), so they see nothing
 * of the story's text. They do see the story's details, its title, writer and blurb, like any
 * other story (S1-E11-36; Robert, 11 Nov 2026, replacing the S1-E4-04 "title only" criterion, so
 * board 3.8's blurb is right again). The notice names the story's real rating, and offers
 * "Log in to check if you can read it". No doodles and no icon: a plain notice.
 * Who uses it: ChapterReaderPage and StoryPage, when their read answered nothing and
 * useStoryPreview() found a hidden rating.
 */
import { Link } from 'react-router';

import type { HiddenStoryPreview } from '../api/storyPreview';
import { useSharedLinkTranslation } from '../registerSharedLinkTranslations';
import { languageAttributes } from '@/lib/text-direction';

/**
 * Renders the notice.
 *
 * @returns the title as the page's H1, then the notice
 */
export function NoPreviewNotice({ preview }: { preview: HiddenStoryPreview }) {
  const { t } = useSharedLinkTranslation();
  return (
    <div className="flex flex-col gap-6">
      <title>{preview.title}</title>
      <h1
        {...languageAttributes(preview.languageCode)}
        className="m-0 type-title lg:type-display break-words"
      >
        {preview.title}
      </h1>
      {preview.writerName === null ? null : (
        <p className="m-0 type-body text-ink-muted">
          {t('linkPreview.byWriter', { name: preview.writerName })}
        </p>
      )}
      {preview.blurb === '' ? null : (
        <p
          {...languageAttributes(preview.languageCode)}
          className="m-0 max-w-[640px] type-body leading-relaxed text-ink-muted"
        >
          {preview.blurb}
        </p>
      )}
      <section
        aria-labelledby="no-preview-title"
        className="flex max-w-[640px] flex-col items-start gap-2 rounded-card border border-border bg-tint px-6 py-4"
      >
        <h2 id="no-preview-title" className="m-0 type-body font-bold text-ink-heading">
          {t('teaser.noPreviewTitle')}
        </h2>
        <p className="m-0 type-body leading-normal text-ink-muted">
          {t(`teaser.noPreviewBody_${preview.rating}`)}
        </p>
        <Link
          to="/sign-in"
          className="mt-1 inline-flex min-h-6 items-center type-body font-semibold text-link underline"
        >
          {t('teaser.noPreviewLogIn')}
        </Link>
      </section>
    </div>
  );
}
