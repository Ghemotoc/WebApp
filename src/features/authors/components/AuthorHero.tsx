/**
 * AuthorHero: the top band of a classic writer's page: the portrait with its credit, the trail, the
 * name, who the writer was and one line that makes a reader curious (story S1-E5-17; board A20).
 *
 * A writer without a portrait or without texts keeps the name; nothing stands in for them.
 * Who shows it: AuthorPage. What it calls: useAuthorPortrait and Breadcrumb.
 */
import { useTranslation } from 'react-i18next';

import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { PageContainer } from '@/components/ui/PageContainer';
import { languageAttributes } from '@/lib/text-direction';

import type { AuthorPageData, AuthorPortrait, PortraitLicence } from '../api/authorPage';
import { useAuthorPortrait } from '../hooks/useAuthorPage';
import { authorTextFor, authorYears } from '../lib/authorWords';
import { useAuthorPagesTranslation } from '../registerAuthorPagesTranslations';

/** The licences whose name is the same in every language. */
const licenceNames: Record<Exclude<PortraitLicence, 'public_domain'>, string> = {
  cc0: 'CC0',
  cc_by: 'CC BY',
  cc_by_sa: 'CC BY-SA',
};

/**
 * The portrait with who made it and its licence, which links to where it comes from.
 *
 * @param props.portrait - the picture and its credit
 * @param props.name - the writer's name, for the alternative text
 * @returns the figure
 */
function Portrait({ portrait, name }: { portrait: AuthorPortrait; name: string }) {
  const { t } = useAuthorPagesTranslation();
  const { data: address } = useAuthorPortrait(portrait.path);
  // While the address loads, and if there is none, the box keeps its place and stays empty.
  const picture = 'h-[250px] w-[200px] rounded-card min-[761px]:h-[325px] min-[761px]:w-[260px]';
  const { licence } = portrait;
  return (
    <figure className="m-0 flex w-[200px] flex-col gap-2 min-[761px]:w-[260px]">
      {typeof address === 'string' ? (
        <img
          src={address}
          alt={t('portrait.alt', { name })}
          className={`${picture} object-cover object-[50%_20%]`}
        />
      ) : (
        <span aria-hidden="true" className={`${picture} block bg-surface`} />
      )}
      <figcaption className="type-meta text-ink-muted wrap-anywhere">
        {portrait.credit !== null && <span className="block">{portrait.credit}</span>}
        <a
          href={portrait.sourceUrl}
          rel="nofollow ugc noopener"
          target="_blank"
          className="hit-target text-link underline underline-offset-3"
        >
          {licence === 'public_domain' ? t('portrait.publicDomain') : licenceNames[licence]}
        </a>
      </figcaption>
    </figure>
  );
}

/**
 * The line under the name: "1839–1889 · Romanian storyteller from Humulești".
 *
 * @param props.author - the page
 * @returns the line, or nothing for a writer nobody has described yet (the facts show the years)
 */
function LeadLine({ author }: { author: AuthorPageData }) {
  const { t, i18n } = useAuthorPagesTranslation();
  const lede = authorTextFor(author.texts, 'lede', i18n.language);
  if (lede === null) return null;
  const years = authorYears(author, (year) => t('yearBeforeChrist', { year }));
  return (
    <p className="m-0 type-lead">
      {years !== null && years.label === 'lived' && `${years.text} · `}
      <span {...languageAttributes(lede.language)}>{lede.text}</span>
    </p>
  );
}

/**
 * Renders the band.
 *
 * @param props.author - the page
 * @returns the hero section
 */
export function AuthorHero({ author }: { author: AuthorPageData }) {
  const { i18n } = useAuthorPagesTranslation();
  const { t: common } = useTranslation();
  const hook = authorTextFor(author.texts, 'hook', i18n.language);
  const columns = author.portrait === null ? '' : 'min-[761px]:grid-cols-[260px_minmax(0,1fr)]';
  return (
    <section aria-labelledby="author-name" className="bg-hero">
      <PageContainer
        className={`grid grid-cols-[minmax(0,1fr)] items-center gap-6 pt-6 pb-10 min-[761px]:gap-12 ${columns}`}
      >
        {author.portrait !== null && <Portrait portrait={author.portrait} name={author.name} />}
        <div className="flex min-w-0 flex-col gap-3">
          <Breadcrumb
            label={common('website.help.breadcrumb')}
            steps={[
              { label: common('nav.read'), to: '/discover' },
              { label: common('nav.menu.classics'), to: '/classics' },
              { label: author.name },
            ]}
          />
          <h1
            id="author-name"
            className="m-0 type-display wrap-anywhere text-ink-heading min-[761px]:type-display-2 min-[1181px]:type-display-1"
          >
            {author.name}
          </h1>
          <LeadLine author={author} />
          {hook !== null && (
            <p
              {...languageAttributes(hook.language)}
              className="m-0 max-w-[600px] font-heading type-subheading font-normal text-ink-heading"
            >
              {hook.text}
            </p>
          )}
        </div>
      </PageContainer>
    </section>
  );
}
