/**
 * ForumSearchForm: "Search forum threads and posts" (bundle FORUMS-1, part f; S1-E8-10; board
 * 5.1's search field).
 *
 * The field and "Search". On Together (board F01) the button is quiet; on the results page (board
 * F02) it is the page's one main button and the words searched stay in the field. The filters sit
 * beside the results since NEWLOOK-9b (ForumSearchFilters).
 * Submitting opens /forums/search with the search in the address, so the back button and a
 * shared link both work; a new search keeps the forum, author and order already picked.
 * Who uses it: ForumsPage and ForumSearchPage. What it calls: the router.
 */
import { useId, useState, type FormEvent } from 'react';
import { useNavigate } from 'react-router';

import { Button } from '@/components/ui/Button';
import { SearchInput } from '@/components/ui/SearchInput';

import type { ForumSearchQuery } from '../api/forumSearch';
import { forumSearchAddress } from '../lib/forumSearchAddress';
import { useForumsTranslation } from '../registerForumsTranslations';

/** An empty search, for the forum index. */
const emptySearch: ForumSearchQuery = { term: '', forumSlug: null, authorHandle: null };

/**
 * Renders the form.
 *
 * @param props.initial - the search already made (the results page), or none (the index)
 * @param props.isMainButton - true on the results page, where Search is the one main button
 * @returns the search form
 */
export function ForumSearchForm({
  initial = emptySearch,
  isMainButton = false,
}: {
  initial?: ForumSearchQuery;
  isMainButton?: boolean;
}) {
  const { t } = useForumsTranslation();
  const navigate = useNavigate();
  const id = useId();
  const [search, setSearch] = useState(initial);

  /** Opens the results page for what was typed. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    void navigate(forumSearchAddress(search));
  }

  return (
    <form role="search" onSubmit={handleSubmit}>
      <div className="flex flex-wrap items-center gap-3">
        <div className="min-w-0 flex-[1_1_420px]">
          <SearchInput
            id={`${id}-term`}
            name="q"
            label={t('search.label')}
            placeholder={t('search.title')}
            value={search.term}
            onChange={(event) => setSearch({ ...search, term: event.target.value })}
          />
        </div>
        <Button type="submit" variant={isMainButton ? 'primary' : 'secondary'} size="lg">
          {t('search.submit')}
        </Button>
      </div>
    </form>
  );
}
