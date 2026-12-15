/**
 * PageSearchWordsSection: "Page titles and descriptions" on Staff › Website › Search and sharing,
 * where the owner and admins write the Meta Title and Meta Description of every public page that
 * has no editor of its own (bundle SEO-META-1; Robert, 15 Dec 2026, 06:19 UTC: "all pages have a
 * Meta Title, Meta Description ... for me to be able to edit easier", like the SEO table of his
 * other site).
 *
 * The fixed pages (Read, Together, Help, Contact us, Join, Log in, the legal pages) are always
 * listed; a genre, tag or category page is added by its address and stays listed once saved. Each
 * page has English and Romanian fields; empty fields keep the automatic words. The home page, help
 * pages, guides and landing pages keep their Search and sharing box in their own editors. Every
 * change is in the audit log, linked as "Staff history".
 * Who shows it: SearchSharingTab. What it calls: usePageSearchWords, useSavePageSearchWords,
 * PageSearchWordsRow and AddPageAddress.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';

import { PageSearchWordsError, type PageSearchWordsChange } from '../../api/staff/pageSearchWords';
import { usePageSearchWords, useSavePageSearchWords } from '../../hooks/usePageSearchWords';
import { listedPagePaths } from '../../lib/pageSearchCatalogue';

import { AddPageAddress } from './AddPageAddress';
import { PageSearchWordsRow } from './PageSearchWordsRow';

/** What the section says after a save: nothing, saved, or a failure word. */
type SaveMessage = 'none' | 'saved' | PageSearchWordsError['failure'];

/**
 * The message after a save, in words.
 *
 * @returns the notice, or nothing
 */
function SaveNotice({ message }: { message: SaveMessage }) {
  const { t } = useTranslation('websiteAdmin');
  if (message === 'none') return null;
  if (message === 'saved') return <Notice tone="success">{t('pageSearch.saved')}</Notice>;
  return <Notice tone="error">{t(`pageSearch.failures.${message}`)}</Notice>;
}

/**
 * Renders the section.
 *
 * @returns the intro, the list of pages, the way to add one and the messages
 */
export function PageSearchWordsSection() {
  const { t } = useTranslation('websiteAdmin');
  const words = usePageSearchWords();
  const save = useSavePageSearchWords();
  const [added, setAdded] = useState<string[]>([]);
  const [message, setMessage] = useState<SaveMessage>('none');
  const saved = words.data ?? [];
  const paths = listedPagePaths(
    saved.map((row) => row.path),
    added,
  );

  /** Saves one page's words in one language and says how it went. */
  const saveWords = (change: PageSearchWordsChange) => {
    setMessage('none');
    save.mutate(change, {
      onSuccess: () => setMessage('saved'),
      onError: (error) =>
        setMessage(error instanceof PageSearchWordsError ? error.failure : 'unreachable'),
    });
  };

  return (
    <section
      aria-labelledby="page-search-heading"
      className="flex flex-col gap-4 rounded-card border border-border bg-surface p-6"
    >
      <h2 id="page-search-heading" className="m-0 type-subheading text-ink-heading">
        {t('pageSearch.heading')}
      </h2>
      <p className="m-0 text-ink-muted">
        {t('pageSearch.intro', { placeholder: '{{productName}}' })}
      </p>
      {words.isError && <Notice tone="error">{t('pageSearch.failures.unreachable')}</Notice>}
      <SaveNotice message={message} />
      {words.isPending && <p className="m-0 text-ink-muted">{t('loading')}</p>}
      {words.isSuccess && (
        <ul className="m-0 flex list-none flex-col p-0" aria-label={t('pageSearch.listLabel')}>
          {paths.map((path) => (
            <PageSearchWordsRow
              key={path}
              path={path}
              saved={saved.filter((row) => row.path === path)}
              isBusy={save.isPending}
              isOpen={added.includes(path)}
              onSave={saveWords}
            />
          ))}
        </ul>
      )}
      <AddPageAddress listed={paths} onAdd={(path) => setAdded((earlier) => [...earlier, path])} />
      <Link
        to="/staff/audit-log?action=website.page_search_set"
        className="inline-flex min-h-6 w-fit items-center type-body text-link underline"
      >
        {t('listBackgrounds.history')}
      </Link>
    </section>
  );
}
