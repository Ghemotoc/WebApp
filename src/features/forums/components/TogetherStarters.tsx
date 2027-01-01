/**
 * TogetherStarters: the three ways to start on Together, under the header in every state (story
 * S1-E20-03, board 22 of the design review of 31 Dec 2026): Say hello, Swap a first chapter and
 * What are you reading?, each opening the new thread form of its forum.
 *
 * A visitor lands on the same form after logging in or joining (NewThreadPage). Who shows it:
 * ForumsPage. What it calls: TintCardRow.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { TintCardRow, type TintCardRowItem } from '@/components/ui/TintCardRow';

import { useForumsTranslation } from '../registerForumsTranslations';

/** The three cards: the words' key and the forum whose form each opens. */
const starters = [
  { key: 'hello', forumSlug: 'introductions' },
  { key: 'swap', forumSlug: 'feedback-swap' },
  { key: 'reading', forumSlug: 'book-talk' },
] as const;

/**
 * Renders the section.
 *
 * @param props.isFirst - true while there is no thread yet, which changes the heading
 * @returns the heading and the three cards
 */
export function TogetherStarters({ isFirst }: { isFirst: boolean }) {
  const { t } = useForumsTranslation();
  /** One card's words and its button, as a link drawn as the quiet button. */
  const card = (starter: (typeof starters)[number]): TintCardRowItem => ({
    id: starter.key,
    title: t(`together.${starter.key}.title`),
    line: t(`together.${starter.key}.line`),
    action: (
      <Link
        to={`/forums/${starter.forumSlug}/new`}
        className={buttonClassName({ variant: 'secondary' })}
      >
        {t(`together.${starter.key}.button`)}
      </Link>
    ),
  });
  return (
    <section aria-labelledby="together-starters-heading" className="flex flex-col gap-3">
      <h2 id="together-starters-heading" className="m-0 type-heading">
        {t(isFirst ? 'together.titleNone' : 'together.titleSome')}
      </h2>
      <TintCardRow cards={[card(starters[0]), card(starters[1]), card(starters[2])]} />
    </section>
  );
}
