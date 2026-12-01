/**
 * CommunityBand: "Talk about stories in the forums" on the home page (bundle LOOK-3; board
 * Website-Home, "Community").
 *
 * Board values: a white card band; on one side the text, "Spaces people started" as chips and
 * "Browse the forums"; on the other the busiest threads this week, each with its forum, title and
 * "Started by … · n replies". The words come from the
 * CMS; the threads and spaces come from public_forum_highlights(), which lists only the
 * platform's own forums and public 16+ spaces, never a class, private or under-16 space, and only
 * people who may be put on show. With no threads the list is left out.
 * Who shows it: WebsiteHomePage. What it calls: useForumHighlights, BandText, BandButtons.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import type { HomeBand } from '@/schemas/websiteContent';

import type { ForumHighlights } from '../api/forumHighlights';
import { useForumHighlights } from '../hooks/useForumHighlights';

import { BandButtons } from './BandButtons';
import { BandText } from './BandText';
import { languageAttributes } from '@/lib/text-direction';

/** "Spaces people started", as links. */
function SpaceChips({ spaces }: { spaces: ForumHighlights['spaces'] }) {
  const { t } = useTranslation();
  if (spaces.length === 0) return null;
  return (
    <nav aria-label={t('website.spacesLabel')} className="flex flex-col gap-3">
      <p className="m-0 eyebrow">{t('website.spacesLabel')}</p>
      <ul className="m-0 flex list-none flex-wrap gap-2 p-0">
        {spaces.map((space) => (
          <li key={space.slug}>
            <Link
              to={`/spaces/${encodeURIComponent(space.slug)}`}
              className="inline-flex h-9 items-center rounded-full border border-control-border bg-surface px-4 type-body leading-none font-semibold text-ink-heading no-underline hover:bg-tint"
            >
              {space.name}
            </Link>
          </li>
        ))}
      </ul>
    </nav>
  );
}

/** The busiest threads. */
function ThreadList({ threads }: { threads: ForumHighlights['threads'] }) {
  const { t } = useTranslation();
  if (threads.length === 0) return null;
  return (
    <div className="self-start">
      <ul
        aria-label={t('website.busyThreads')}
        className="m-0 flex list-none flex-col rounded-card border border-border bg-surface p-2 shadow-card"
      >
        {threads.map((thread) => (
          <li
            key={`${thread.forumSlug}-${String(thread.number)}`}
            className="flex flex-col gap-1 border-b border-border p-4 last:border-b-0"
          >
            <span className="type-meta font-semibold text-ink-muted">{thread.forumName}</span>
            <Link
              to={`/forums/${encodeURIComponent(thread.forumSlug)}/${String(thread.number)}`}
              className="font-heading type-long font-bold break-words text-ink-heading no-underline hover:underline"
            >
              {thread.title}
            </Link>
            <span className="type-meta text-ink-muted">
              {t('website.threadLine', { name: thread.starterName, count: thread.replyCount })}
            </span>
          </li>
        ))}
      </ul>
    </div>
  );
}

/**
 * Renders the band.
 *
 * @param props.band - the band's words
 * @param props.language - the words' language
 * @returns the band
 */
export function CommunityBand({ band, language }: { band: HomeBand; language: string }) {
  const { highlights } = useForumHighlights(language);
  return (
    <section
      id="community"
      aria-labelledby="community-band-heading"
      className="grid scroll-mt-6 gap-8 lg:grid-cols-2"
    >
      <div className="flex flex-col gap-6" {...languageAttributes(language)}>
        <BandText band={band} headingId="community-band-heading" tone="page" />
        <SpaceChips spaces={highlights?.spaces ?? []} />
        <BandButtons
          tone="page"
          first={{ label: band.button, to: '/forums' }}
          second={{ label: band.secondaryButton, to: '/spaces' }}
        />
      </div>
      <ThreadList threads={highlights?.threads ?? []} />
    </section>
  );
}
