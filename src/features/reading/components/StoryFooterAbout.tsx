/**
 * StoryFooterAbout: the story statement in the footer of the story page and the reader (CALM-9s;
 * Robert's canvas comments of 23 Nov 2026, boards B01 to B06: "this helps for discoverability").
 *
 * "Read for free [Title], a [genre] [type] by [pen name or username], on [site]." (Robert,
 * 27 Nov 2026, 22:44 UTC) with the title in
 * <cite> and the name linking to the profile; "For mature readers." for 18+ only; then the blurb;
 * then the closing line the SEO thread wrote for the page: the story page's, the reader's (naming
 * the chapter) or a classic's (FOOTER-SEO-1; statementClosingLine). The words
 * come from src/lib/story-statement.ts, the same builder the page's search tags use, so people and
 * search engines read the same statement. Real, visible text: never hidden.
 * Who uses it: AppLayout, in the Footer's first place, while useStoryStatement gives a statement.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { brand } from '@/config/brand';
import {
  statementClosingLine,
  statementSentence,
  type StatementPiece,
  type StoryStatementWords,
} from '@/lib/story-statement';

import type { StoryStatement } from '../api/storyStatement';

/**
 * One piece of the sentence: the title as a <cite>, the writer as a profile link, or words.
 *
 * @param props.piece - the piece
 * @param props.writerHandle - the username for the link, or null for a classic's author
 * @returns the piece
 */
function SentencePiece({
  piece,
  writerHandle,
}: {
  piece: StatementPiece;
  writerHandle: string | null;
}) {
  if (piece.kind === 'title') return <cite className="font-semibold not-italic">{piece.text}</cite>;
  if (piece.kind === 'writer' && writerHandle !== null) {
    // Underlined: a link inside a sentence must not rely on colour alone (WCAG 1.4.1, axe
    // link-in-text-block). White like the footer's words: raspberry on the Revolver band is 2.7:1
    // (NEWLOOK-2).
    return (
      <Link to={`/u/${writerHandle}`} className="text-on-footer underline underline-offset-2">
        {piece.text}
      </Link>
    );
  }
  return <>{piece.text}</>;
}

/**
 * Renders the statement.
 *
 * @param props.statement - the story's facts, blurb and the writer's username
 * @returns the paragraphs
 */
export function StoryFooterAbout({ statement }: { statement: StoryStatement }) {
  const { t, i18n } = useTranslation('reading');
  // The sentence's words in the interface language (the reading namespace's storyFooter keys).
  const words = t('storyFooter', { returnObjects: true }) as StoryStatementWords;
  // The genre comes in the story's own language, so a sentence in another language leaves it out.
  const isInStoryLanguage = statement.facts.languageCode === i18n.language;
  const facts = { ...statement.facts, genre: isInStoryLanguage ? statement.facts.genre : null };
  const pieces = statementSentence(facts, words, brand.productName);

  return (
    // overflow-wrap anywhere and min-w-0: a title or name that is one long word wraps inside a 390 px screen instead of widening the footer.
    <div className="w-full max-w-[46ch] min-w-0 type-body wrap-anywhere">
      <p className="m-0 text-on-footer">
        {pieces.map((piece, index) => (
          <SentencePiece key={index} piece={piece} writerHandle={statement.writerHandle} />
        ))}
      </p>
      {statement.facts.isMature && (
        <p className="mt-4 mb-0 text-on-footer">{words.matureReaders}.</p>
      )}
      {statement.blurb.trim() !== '' && (
        <p className="mt-4 mb-0 type-meta text-on-footer">{statement.blurb}</p>
      )}
      <p className="mt-4 mb-0 type-meta text-on-footer">
        {statementClosingLine(
          words,
          statement.facts,
          {
            isClassic: statement.writerHandle === null,
            chapterName: statement.chapterName ?? null,
            isStoryPage: (statement.chapterName ?? null) === null,
          },
          brand.productName,
        )}
      </p>
    </div>
  );
}
