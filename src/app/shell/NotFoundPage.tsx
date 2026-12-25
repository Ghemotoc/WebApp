/**
 * NotFoundPage: "This page isn't here", for any address the app doesn't know (story S1-E2-QA,
 * from Robert's staging check, 17 Oct 2026; redrawn in bundle 10 and, on the joining band, in
 * NEWLOOK-12b, board J29).
 *
 * As on board J29: the lilac band with "Lost the thread." and a lead at the left, and a white card
 * at the right with the heading, one line, a search field with Search beside it (S1-E5-28), the
 * main "Go to Read" and the quiet "Go to Home" under it, both as wide as the card.
 * It asks search engines to leave the address out (noindex) and shows the general footer text
 * (S1-E1-13).
 * Who shows it: the router's catch-all route (src/app/router.tsx).
 * What it calls: JoinBand, JoinBandTitle, SearchInput, buttonClassName and useFooterPageValues.
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router';

import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { SearchInput } from '@/components/ui/SearchInput';
import { brand } from '@/config/brand';

import { useFooterPageValues } from './useFooterPageValues';

/**
 * The search field in the card: Search or Enter opens Search with the words typed, or Search itself when
 * the field is blank.
 *
 * @returns the search form
 */
function NotFoundSearch() {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const [words, setWords] = useState('');

  /** Opens Search with the typed words. */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    const term = words.trim();
    void navigate(term === '' ? '/search' : `/search?q=${encodeURIComponent(term)}`);
  }

  return (
    <form
      role="search"
      onSubmit={handleSubmit}
      className="flex items-center gap-3 max-sm:flex-col max-sm:items-start"
    >
      <div className="min-w-0 flex-1 max-sm:w-full">
        <SearchInput
          id="not-found-search"
          enterKeyHint="search"
          label={t('notFound.searchLabel', { productName: brand.productName })}
          placeholder={t('notFound.searchPlaceholder')}
          value={words}
          onChange={(event) => setWords(event.target.value)}
        />
      </div>
      <Button type="submit" variant="secondary" className="h-13 max-sm:h-11">
        {t('nav.search')}
      </Button>
    </form>
  );
}

/**
 * The card: the heading, the line, the search and the two ways on.
 *
 * @returns the card's content
 */
function NotFoundCard() {
  const { t } = useTranslation();
  return (
    <>
      <h2 id="not-found-heading" className="m-0 type-title text-ink-heading">
        {t('notFound.heading')}
      </h2>
      <p className="m-0 type-body text-ink-muted">{t('notFound.body')}</p>
      <NotFoundSearch />
      <Link to="/discover" className={buttonClassName({ size: 'hero' }, 'w-full')}>
        {t('notFound.goDiscover')}
      </Link>
      <Link to="/" className={buttonClassName({ variant: 'secondary' }, 'w-full')}>
        {t('notFound.goHome')}
      </Link>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the "page not found" band
 */
export function NotFoundPage() {
  const { t } = useTranslation();
  // The general footer text: the address may look like a real page's ("/ro/search").
  useFooterPageValues({}, 'fallback');
  return (
    <>
      <title>{t('notFound.documentTitle')}</title>
      <meta name="robots" content="noindex" />
      <JoinBand
        intro={
          <JoinBandTitle
            lines={[t('notFound.titleLine1'), t('notFound.titleLine2')]}
            lead={t('notFound.lead', { productName: brand.productName })}
          />
        }
        card={<NotFoundCard />}
        cardLabel={t('notFound.heading')}
      />
    </>
  );
}
