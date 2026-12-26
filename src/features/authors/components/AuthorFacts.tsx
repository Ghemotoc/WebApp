/**
 * AuthorFacts: the line under the hero: how many works, when the writer lived, the languages they
 * wrote in, and the page's one main button, "Start with <title>" (story S1-E5-17; board A20).
 *
 * Who shows it: AuthorPage. What it calls: authorYears and writtenInNames.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { PageContainer } from '@/components/ui/PageContainer';
import { languageNameIn } from '@/lib/language-names';
import { languageAttributes } from '@/lib/text-direction';

import type { AuthorPageData } from '../api/authorPage';
import { authorYears, writtenInNames } from '../lib/authorWords';
import { useAuthorPagesTranslation } from '../registerAuthorPagesTranslations';

/**
 * One fact: its label over its value.
 *
 * @returns the pair, for a description list
 */
function Fact({ label, value }: { label: string; value: string }) {
  return (
    <div className="min-w-0">
      <dt className="type-meta text-ink-muted">{label}</dt>
      <dd className="m-0 font-heading type-subheading text-ink-heading">{value}</dd>
    </div>
  );
}

/**
 * The main button and the language the work is in.
 *
 * @param props.best - the work to start with
 * @returns the button over its language
 */
function StartButton({ best }: { best: AuthorPageData['best'] }) {
  const { t, i18n } = useAuthorPagesTranslation();
  // The title may be in another language than the page; its own words get their language
  // (WCAG 3.1.2), so the sentence is split around it.
  const [before = '', after = ''] = t('startWith', { title: '\n' }).split('\n');
  return (
    <div className="grid w-full min-w-0 gap-2 text-center min-[761px]:w-auto min-[761px]:max-w-[480px]">
      <Link
        to={`/s/${best.slug}`}
        className={buttonClassName(
          {},
          'h-auto min-h-11 py-2 wrap-anywhere min-[600px]:whitespace-normal',
        )}
      >
        <span>
          {before}
          <span {...languageAttributes(best.languageCode)}>{best.title}</span>
          {after}
        </span>
      </Link>
      <span className="type-meta text-ink-muted">
        {t('inLanguage', { language: languageNameIn(best.languageCode, i18n.language) })}
      </span>
    </div>
  );
}

/**
 * Renders the line.
 *
 * @param props.author - the page
 * @returns the facts and the button
 */
export function AuthorFacts({ author }: { author: AuthorPageData }) {
  const { t, i18n } = useAuthorPagesTranslation();
  const years = authorYears(author, (year) => t('yearBeforeChrist', { year }));
  const works = new Intl.NumberFormat(i18n.language).format(author.worksCount);
  return (
    <div className="border-b border-border">
      <PageContainer className="flex flex-wrap items-center justify-between gap-x-12 gap-y-6 py-6">
        <dl className="m-0 flex min-w-0 flex-wrap gap-x-8 gap-y-4 min-[761px]:gap-x-12">
          <Fact label={t('facts.works')} value={works} />
          {years !== null && <Fact label={t(`facts.${years.label}`)} value={years.text} />}
          {author.languages.length > 0 && (
            <Fact
              label={t('facts.wroteIn')}
              value={writtenInNames(author.languages, i18n.language)}
            />
          )}
        </dl>
        <StartButton best={author.best} />
      </PageContainer>
    </div>
  );
}
