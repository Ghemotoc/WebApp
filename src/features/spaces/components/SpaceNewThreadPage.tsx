/**
 * SpaceNewThreadPage: start a thread in a space, at /spaces/:spaceSlug/new (bundle FORUMS-2,
 * part a; S1-E8-06; the forums' new-thread card in the space).
 *
 * Who shows it: the router; "New thread" on a space's page links here.
 * What it shows: the space and "New thread", then the forums'
 * NewThreadForm on the space's own forum; signed out, a link to log in; someone who can't post
 * in the space, the way back to join it. The database checks again (refuse_space_writer()).
 * New look (NEWLOOK-9b, board F09): the breadcrumb (Together › Spaces › the space › New thread),
 * the space's name as an eyebrow over the display title, the form straight on the page (no card,
 * 720 px at most), and the space's rules with "See the space" as a box in the 400 px side column
 * from 1200 px; below that the box follows the form.
 * What it calls: useSpace → space_page(); NewThreadForm → start_forum_thread(); SpaceBreadcrumb;
 * SpaceRulesCard.
 */
import { Link, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { useSession } from '@/features/auth/hooks/useSession';
import { NewThreadForm } from '@/features/forums/components/NewThreadForm';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { Space } from '../api/spaces';
import { useSpace } from '../hooks/useSpaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { SpaceBreadcrumb } from './SpaceBreadcrumb';
import { SpaceNotFound } from './SpaceNotFound';
import { SpaceRulesCard } from './SpaceRulesCard';

/**
 * What goes in the card: the form, or why there is none.
 *
 * @param props.space - the space
 * @returns the form, the log-in link or the "can't post" note
 */
function SpaceNewThreadBody({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  const { userId, isKnown } = useSession();
  if (!isKnown) return <PagePlaceholder shape="text" isInsidePage />;
  if (userId === null)
    return (
      <Link to="/sign-in" className="inline-flex min-h-6 items-center text-link underline">
        {t('join.logIn')}
      </Link>
    );
  if (!space.viewer.canPost)
    return (
      <Notice tone="info">
        <Link to={`/spaces/${space.slug}`} className="text-link underline">
          {t('newThread.cannotPost')}
        </Link>
      </Notice>
    );
  return <NewThreadForm forumSlug={space.forumSlug} cancelTo={`/spaces/${space.slug}`} />;
}

/**
 * The page once the space has loaded: the form in the main column, the rules beside it.
 *
 * @param props.space - the space
 * @returns the two columns
 */
function SpaceNewThreadColumns({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  const spaceAddress = `/spaces/${space.slug}`;
  return (
    <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      <div className="flex min-w-0 flex-col gap-8">
        <header className="flex flex-col items-start gap-3">
          <SpaceBreadcrumb space={space} current={t('newThread.heading')} />
          <p className="eyebrow m-0">{space.name}</p>
          <h1 className="m-0 type-display">{t('newThread.heading')}</h1>
        </header>
        <section
          aria-label={t('newThread.eyebrow')}
          className="flex max-w-[720px] min-w-0 flex-col gap-6"
        >
          <SpaceNewThreadBody space={space} />
        </section>
      </div>
      <aside className="flex min-w-0 flex-col gap-5">
        <SpaceRulesCard
          space={space}
          footer={
            <p className="m-0">
              <Link to={spaceAddress} className="type-label text-link underline">
                {t('newThread.seeSpace')}
              </Link>
            </p>
          }
        />
      </aside>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the heading, the form and the rules, or a "not here" note
 */
export function SpaceNewThreadPage() {
  const { t } = useSpacesTranslation();
  const { spaceSlug = '' } = useParams();
  const read = useSpace(spaceSlug);
  const space = read.data;
  return (
    <PageContainer className="flex flex-col gap-6 pt-10 pb-12">
      {read.isError && <Notice tone="error">{t('space.loadFailed')}</Notice>}
      {space === null && <SpaceNotFound />}
      {space !== undefined && space !== null && <SpaceNewThreadColumns space={space} />}
    </PageContainer>
  );
}
