/**
 * TagsAdminPage: Staff › Tags, where the moderation team approves, renames or rejects the tags
 * writers add, and names tags in a newly opened language (CMS-1e; Robert, 30 Oct 2026).
 *
 * Four views, each with its own address: Waiting for approval (/staff/tags), Missing a name
 * (/staff/tags/missing), Approved (/staff/tags/approved, TAGLINKS-1, where staff link older
 * tags to a genre and mood) and Languages (/staff/tags/languages, S1-E18-16, the names a language
 * lacks before it opens). Plain staff components, no doodles. Owner, admin and moderator act; the
 * database refuses everyone else anyway.
 * Who shows it: the router, inside StaffLayout. What it calls: useTagQueue(), and
 * NamesByLanguage for the fourth view.
 */
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { cn } from '@/lib/utils';

import type { TagQueueView } from '../../api/tagStore';
import { useTagQueue, type TagQueue } from '../../hooks/useTagQueue';
import { registerTagsAdminTranslations } from '../../registerTagsAdminTranslations';

import { NamesByLanguage } from './NamesByLanguage';
import { TagDecisionRow } from './TagDecisionRow';

/** The four views: their address and label key (Approved: TAGLINKS-1, to link older tags). */
const views = [
  { view: 'waiting', href: '/staff/tags', labelKey: 'views.waiting' },
  { view: 'missing', href: '/staff/tags/missing', labelKey: 'views.missing' },
  { view: 'approved', href: '/staff/tags/approved', labelKey: 'views.approved' },
  { view: 'languages', href: '/staff/tags/languages', labelKey: 'views.languages' },
] as const;

/** A view of the page: one of the queue's three lists, or the names by language. */
type PageView = TagQueueView | 'languages';

/**
 * The view an address names; anything else is the waiting queue.
 *
 * @param viewPart - the part after /staff/tags/, if any
 * @returns the view
 */
function viewOf(viewPart: string | undefined): PageView {
  return views.find((item) => item.view === viewPart)?.view ?? 'waiting';
}

/**
 * The view links.
 *
 * @returns the navigation
 */
function TagViews({ current }: { current: PageView }) {
  const { t } = useTranslation('tagsAdmin');
  return (
    <nav aria-label={t('views.label')}>
      <ul className="m-0 flex list-none flex-wrap gap-2 p-0">
        {views.map((item) => (
          <li key={item.href}>
            <Link
              to={item.href}
              aria-current={item.view === current ? 'page' : undefined}
              className={cn(
                'inline-flex h-11 items-center rounded-full border border-control-border px-6 type-body font-semibold no-underline',
                item.view === current
                  ? 'bg-primary text-on-primary'
                  : 'bg-surface text-ink-heading',
              )}
            >
              {t(item.labelKey)}
            </Link>
          </li>
        ))}
      </ul>
    </nav>
  );
}

/**
 * What happened last, or why the list can't show; a polite live region.
 *
 * @returns the messages
 */
function QueueFeedback({ queue }: { queue: TagQueue }) {
  const { t } = useTranslation('tagsAdmin');
  const failure = queue.failure?.error ?? queue.loadFailure;
  return (
    <div aria-live="polite" className="flex flex-col gap-2">
      {queue.outcome !== null && <Notice tone="success">{t(`outcomes.${queue.outcome}`)}</Notice>}
      {failure !== null && <Notice tone="error">{t(`failures.${failure.failure}`)}</Notice>}
    </div>
  );
}

/**
 * One view of the queue: what happened last, then a row for each tag.
 *
 * @returns the messages and the list
 */
function TagQueueList({ view }: { view: TagQueueView }) {
  const { t } = useTranslation('tagsAdmin');
  const queue = useTagQueue(view);
  const isEmpty = !queue.isLoading && queue.loadFailure === null && queue.tags.length === 0;
  return (
    <>
      <QueueFeedback queue={queue} />
      {isEmpty && <p className="m-0 text-ink-muted">{t(`empty.${view}`)}</p>}
      <ul className="m-0 flex max-w-[860px] list-none flex-col p-0">
        {queue.tags.map((tag) => (
          <TagDecisionRow key={`${view}-${tag.id}`} tag={tag} view={view} queue={queue} />
        ))}
      </ul>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the Tags screen
 */
export function TagsAdminPage() {
  const { i18n } = useTranslation();
  registerTagsAdminTranslations(i18n);
  const { t } = useTranslation('tagsAdmin');
  const { view: viewPart } = useParams();
  const view = viewOf(viewPart);
  return (
    <PageContainer className="flex flex-col gap-6 pt-12 pb-12">
      <title>{t('documentTitle')}</title>
      <div className="flex max-w-[760px] flex-col gap-2">
        <h1 className="m-0 type-title text-ink-heading">{t('heading')}</h1>
        <p className="m-0 text-ink-muted">{t('intro')}</p>
      </div>
      <TagViews current={view} />
      {view === 'languages' ? <NamesByLanguage /> : <TagQueueList key={view} view={view} />}
    </PageContainer>
  );
}
