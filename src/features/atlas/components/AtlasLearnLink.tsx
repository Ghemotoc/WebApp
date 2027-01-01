/**
 * AtlasLearnLink: a quiet link from Story Atlas to a page that explains it or helps with the writing
 * (S1-E21-04): the Help page about Story Atlas, or the guide about building a character.
 *
 * Who shows it: AtlasHomePage and AtlasFrame (the Help page) and CharactersPage (the guide). What it
 * calls: WebsiteLink, so the address keeps the reader's language.
 */
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { guidePath } from '@/features/guides/lib/guideAddresses';
import { cn } from '@/lib/utils';

import { useAtlasTranslation } from '../registerAtlasTranslations';

/** The pages a link can lead to, by the name of their words in atlas.json ("learn"). */
const learnAddresses = {
  help: '/help/how-to-story-atlas',
  characterGuide: guidePath('characters', 'making-characters-people-care-about'),
} as const;

/** What the link needs. */
export interface AtlasLearnLinkProps {
  /** Which page it leads to. */
  page: keyof typeof learnAddresses;
  /** More classes, for its place on the page. */
  className?: string;
}

/**
 * Renders the link.
 *
 * @param props.page - the Help page or the guide
 * @param props.className - more classes, for its place on the page
 * @returns the underlined link
 */
export function AtlasLearnLink({ page, className }: AtlasLearnLinkProps) {
  const { t } = useAtlasTranslation();
  return (
    <WebsiteLink
      to={learnAddresses[page]}
      className={cn('w-fit type-body text-link underline', className)}
    >
      {t(`learn.${page}`)}
    </WebsiteLink>
  );
}
