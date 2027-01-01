/**
 * ImportSide: the column beside the import (story S1-E3-31, boards D24 to D27).
 *
 * On step 1 it says how chapters are found, what stays and how to get a file out of Google Docs or
 * Pages. On steps 2 and 3 it says which story the drafts go into, and that the file isn't kept.
 * Who shows it: ImportManuscriptPage. What it calls: ImportBox and the word for "chapter" in the
 * story's language.
 */
import { useTranslation } from 'react-i18next';

import { MetaLine } from '@/components/ui/MetaLine';
import type { MyStory } from '@/features/writing/api/stories';
import { languageNameIn } from '@/lib/language-names';

import { chapterWordsFor } from '../lib/chapterLine';
import type { ReviewChapter } from '../lib/reviewChapters';
import { useImportTranslation } from '../registerManuscriptImportTranslations';

import { ImportBox } from './ImportBox';

/** What the column needs. */
interface ImportSideProps {
  story: MyStory;
  /** The chapters that will be saved; null on step 1. */
  kept: ReviewChapter[] | null;
}

/** Step 1: three short answers. */
function AboutFiles({ languageCode }: { languageCode: string }) {
  const { t } = useImportTranslation();
  const chapterWord = chapterWordsFor(languageCode).shownAs;
  return (
    <>
      <ImportBox title={t('import.about.foundTitle')}>
        <p className="m-0 type-body">{t('import.about.found', { chapterWord })}</p>
      </ImportBox>
      <ImportBox title={t('import.about.staysTitle')}>
        <p className="m-0 type-body">{t('import.about.stays')}</p>
      </ImportBox>
      <ImportBox title={t('import.about.docsTitle')}>
        <p className="m-0 type-body">{t('import.about.docs')}</p>
      </ImportBox>
    </>
  );
}

/** Steps 2 and 3: the story the drafts go into. */
function SavesTo({ story, kept }: { story: MyStory; kept: ReviewChapter[] }) {
  const { t, i18n } = useImportTranslation();
  const { t: tWriting } = useTranslation('writing');
  const words = kept.reduce((sum, chapter) => sum + chapter.words, 0);
  return (
    <>
      <ImportBox title={t('review.savesTo')}>
        <p className="m-0 type-label font-semibold wrap-anywhere text-ink">{story.title}</p>
        <MetaLine
          facts={[
            { text: tWriting(`categories.${story.categorySlug}`) },
            { text: languageNameIn(story.languageCode, i18n.language) },
          ]}
        />
        <MetaLine
          facts={[
            { text: t('counted.drafts', { count: kept.length }) },
            { text: t('counted.words', { count: words }) },
          ]}
        />
      </ImportBox>
      <ImportBox>
        <p className="m-0 type-body">{t('import.box.kept')}</p>
      </ImportBox>
    </>
  );
}

/**
 * Renders the column.
 *
 * @returns the aside for the open step
 */
export function ImportSide({ story, kept }: ImportSideProps) {
  const { t } = useImportTranslation();
  return (
    <aside aria-label={t('import.reader.about')} className="flex min-w-0 flex-col gap-5">
      {kept === null ? (
        <AboutFiles languageCode={story.languageCode} />
      ) : (
        <SavesTo story={story} kept={kept} />
      )}
    </aside>
  );
}
