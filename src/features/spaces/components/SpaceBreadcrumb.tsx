/**
 * SpaceBreadcrumb: "Forums › Spaces › Fantasy writers' circle", every step but the last a link
 * (bundle FORUMS-2, part a; S1-E8-06; the board's breadcrumb).
 * The shared Breadcrumb draws it, with the small chevron between the steps (S1-E3-23).
 * Who uses it: SpacePage, NewSpacePage, SpaceSettingsPage and SpaceNewThreadPage.
 */
import { Breadcrumb } from '@/components/ui/Breadcrumb';

import { useSpacesTranslation } from '../registerSpacesTranslations';

/** What the breadcrumb needs. */
interface SpaceBreadcrumbProps {
  /** The space between "Spaces" and the page, as a link (the settings and new-thread pages). */
  space?: { slug: string; name: string };
  /** The page's own name, the last step. */
  current: string;
}

/**
 * Renders the breadcrumb.
 *
 * @returns the navigation landmark named "Where you are"
 */
export function SpaceBreadcrumb({ space, current }: SpaceBreadcrumbProps) {
  const { t } = useSpacesTranslation();
  // The space is a step of its own only on the pages under it.
  const spaceStep = space === undefined ? [] : [{ label: space.name, to: `/spaces/${space.slug}` }];
  return (
    <Breadcrumb
      label={t('space.breadcrumb')}
      steps={[
        { label: t('space.forums'), to: '/forums' },
        { label: t('title'), to: '/spaces' },
        ...spaceStep,
        { label: current },
      ]}
    />
  );
}
