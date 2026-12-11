/**
 * AtlasSearchBox: the search box in the Story Atlas top bar (story S1-E17-30: "Given any Story
 * Atlas page, when I look at the top bar, then the search box is there").
 *
 * A small form: what the writer types goes to the search page, /plan/s/<slug>/search?q=…, which
 * shows the results grouped by type. It is a 240 px, 44 px field alone, sent with Enter (boards
 * E21 to E34, NEWLOOK-8a; the kit's .atsearch). On the search page it holds the query, as board
 * E34 draws it, and a new search from the page starts here; the page has no field of its own. An
 * empty or one-letter search still opens the page, which says "Type at least 2 letters to
 * search." (design books item 9: sending is never refused).
 * Who uses it: AtlasTopBar. What it calls: React Router's navigate.
 */
import { useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router';

import { SearchInput } from '@/components/ui/SearchInput';

import { useAtlasTranslation } from '../registerAtlasTranslations';

/** The form, starting from the query it was opened with. */
function SearchForm({ slug, startQuery }: { slug: string; startQuery: string }) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const [typed, setTyped] = useState(startQuery);
  return (
    <form
      onSubmit={(submitted) => {
        submitted.preventDefault();
        // Even an empty box opens the page, which says how much to type (story 6.15).
        void navigate(`/plan/s/${slug}/search?q=${encodeURIComponent(typed.trim())}`);
      }}
    >
      <SearchInput
        id="atlas-search"
        label={t('search.label')}
        placeholder={t('search.placeholder')}
        maxLength={200}
        isCompact
        value={typed}
        onChange={(changed) => setTyped(changed.target.value)}
      />
    </form>
  );
}

/**
 * Renders the box.
 *
 * @param props.slug - the story open now, the only one searched
 * @returns the search form, holding the search page's query when there is one
 */
export function AtlasSearchBox({ slug }: { slug: string }) {
  const [searchParams] = useSearchParams();
  const query = searchParams.get('q') ?? '';
  return (
    <div role="search" className="w-full min-w-0 min-[1024px]:w-60">
      {/* Keyed by the query, so a new search (or Back) shows the words searched. */}
      <SearchForm key={query} slug={slug} startQuery={query} />
    </div>
  );
}
