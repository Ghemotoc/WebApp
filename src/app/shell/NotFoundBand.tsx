/**
 * NotFoundBand: what a visitor sees on "This page isn't here" (story S1-E2-QA; the band of
 * NEWLOOK-12b, board J29).
 *
 * As on board J29: the lilac band with "Lost the thread." and a lead at the left, and a white card
 * at the right with the heading, one line, a search field with Search beside it (S1-E5-28), the
 * main "Go to Read" and the quiet "Go to Home" under it, both as wide as the card.
 * It is a file of its own so that only a visitor of a missing page downloads it: NotFoundPage
 * travels with every page of the site (S1-E5-28).
 * Who shows it: NotFoundPage. What it calls: JoinBand, SearchInput and the router.
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { SearchInput } from '@/components/ui/SearchInput';
import { brand } from '@/config/brand';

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
      <button
        type="submit"
        className={buttonClassName({ variant: 'secondary' }, 'h-13 max-sm:h-11')}
      >
        {t('nav.search')}
      </button>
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
 * Renders the band.
 *
 * @returns the title and lead at the left and the card at the right
 */
export function NotFoundBand() {
  const { t } = useTranslation();
  return (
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
  );
}
