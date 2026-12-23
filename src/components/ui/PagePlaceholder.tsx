/**
 * PagePlaceholder: grey blocks in the shape of a whole page, shown while the page fetches what it
 * shows (skeleton screens; Robert, 10 Dec 2026, 19:16 UTC: "when content needs to load we'd have
 * that loading effect", with YouTube, Medium and LinkedIn examples).
 *
 * It replaces the empty page or the bare "Loading" word a page showed while it waited. Unlike the
 * row and comment placeholders (PlaceholderShelf, PlaceholderComments), it shows at once rather
 * than after 300 ms (design books item 15): it follows the start-up placeholder in index.html or a
 * page that has just been opened, so waiting would leave the page blank for a moment, which is what
 * Robert asked to end. A page whose content is already in the cache never draws it.
 * The shapes are hidden from screen readers; one short "Loading the page…" line says it instead,
 * inside an aria-busy block.
 * Who uses it: member and visitor pages while their first read is out, and the router's
 * HydrateFallback while a page's code downloads on the first visit (src/app/router.tsx).
 * What it calls: PageContainer and the shapes in PagePlaceholderShapes.tsx.
 */
import { useTranslation } from 'react-i18next';

import { PageContainer } from './PageContainer';
import {
  ReaderShape,
  RowsShape,
  ShelfShape,
  StoryShape,
  TitleShape,
  LinesShape,
  type RowKind,
} from './PagePlaceholderShapes';

/**
 * The page shapes:
 * - page: a title and two shelves of covers (Home, Read, lists of stories, the first visit);
 * - story: a story page (cover, title, blurb, buttons and chapter rows);
 * - reader: a chapter, title over a 720 px column of text;
 * - list: a title and rows with a small cover (Library lists, bookshelves);
 * - people: a title and rows with a face (forums, threads, messages, notifications);
 * - text: a title and paragraphs (settings, legal pages, help, stats).
 */
export type PagePlaceholderShape = 'page' | 'story' | 'reader' | 'list' | 'people' | 'text';

/** What the placeholder needs. */
export interface PagePlaceholderProps {
  /** The page shape to draw; a title and two shelves when left out. */
  shape?: PagePlaceholderShape;
  /**
   * True when the page already shows its own title and column and only its body is waiting (a
   * list under its heading, a settings form): the shapes then draw without a column or a title.
   */
  isInsidePage?: boolean;
}

/**
 * Renders the page's grey shapes in the page's own column, or only its body's shapes.
 *
 * @param props.shape - which page shape to draw
 * @param props.isInsidePage - true to draw only the body, under a title the page already shows
 * @returns the aria-busy block with the shapes
 */
export function PagePlaceholder({ shape = 'page', isInsidePage = false }: PagePlaceholderProps) {
  const { t } = useTranslation();
  // Step 1: the body alone, when the page already draws its column and title.
  if (isInsidePage) {
    return (
      <div aria-busy="true" className="w-full" data-testid="page-placeholder">
        <p className="sr-only">{t('loading.page')}</p>
        <div aria-hidden="true">
          <BodyShapeFor shape={shape} />
        </div>
      </div>
    );
  }
  // Step 2: the whole page, in the same column the page will use, and at least as tall as the
  // window: the footer then stays below it instead of showing first and jumping down (SPEED-2).
  return (
    <div aria-busy="true" className="min-h-dvh w-full py-12" data-testid="page-placeholder">
      <p className="sr-only">{t('loading.page')}</p>
      <div aria-hidden="true">
        <PageContainer narrow={shape === 'text'}>
          <ShapeFor shape={shape} />
        </PageContainer>
      </div>
    </div>
  );
}

/**
 * Picks the body shapes for one page shape, without a title.
 *
 * @param props.shape - which page shape to draw
 * @returns the shapes
 */
function BodyShapeFor({ shape }: { shape: PagePlaceholderShape }) {
  if (shape === 'list' || shape === 'people') {
    return <RowsShape rowCount={6} rowKind={ROW_KIND_FOR[shape]} />;
  }
  if (shape === 'text') {
    return (
      <div className="flex flex-col gap-8">
        <LinesShape lineCount={6} />
        <LinesShape lineCount={5} />
      </div>
    );
  }
  return <ShapeFor shape={shape} />;
}

/** The row starts for the two list shapes. */
const ROW_KIND_FOR: Record<'list' | 'people', RowKind> = { list: 'cover', people: 'face' };

/**
 * Picks the shapes for one page shape.
 *
 * @param props.shape - which page shape to draw
 * @returns the shapes
 */
function ShapeFor({ shape }: { shape: PagePlaceholderShape }) {
  if (shape === 'story') return <StoryShape />;
  if (shape === 'reader') return <ReaderShape />;
  if (shape === 'list' || shape === 'people') {
    return (
      <div className="flex flex-col gap-8">
        <TitleShape />
        <RowsShape rowCount={6} rowKind={ROW_KIND_FOR[shape]} />
      </div>
    );
  }
  if (shape === 'text') {
    return (
      <div className="flex flex-col gap-8">
        <TitleShape />
        <LinesShape lineCount={6} />
        <LinesShape lineCount={5} />
      </div>
    );
  }
  return (
    <div className="flex flex-col gap-12">
      <TitleShape />
      <ShelfShape />
      <ShelfShape />
    </div>
  );
}
