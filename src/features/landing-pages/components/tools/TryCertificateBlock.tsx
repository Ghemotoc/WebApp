/**
 * TryCertificateBlock: the Classes page's certificate to try (S1-E11-96; the drawing of 23 Dec
 * 2026): a visitor changes the name, the result and the look, and the live certificate beside the
 * choices follows. Nothing is stored or sent.
 * The certificate and its texts load with this block, so other product pages don't carry them; a
 * box of about the same height holds the place until then.
 * Who shows it: ToolBlockView. What it calls: TryCertificateSample (lazy).
 */
import { lazy, Suspense, useId } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { tintClassOf } from '../../lib/tints';

/** The working certificate, in a chunk of its own with the certificate texts. */
const TryCertificateSample = lazy(() => import('./TryCertificateSample'));

/**
 * Renders the band.
 *
 * @returns the section, named by its heading
 */
export function TryCertificateBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const headingId = useId();
  return (
    <section
      aria-labelledby={headingId}
      className={`flex flex-col gap-8 rounded-card px-3 pt-8 pb-3 sm:p-10 lg:gap-10 lg:p-16 ${tintClassOf(block.tint)}`}
    >
      <div className="flex flex-col gap-4 px-2 sm:px-0">
        <h2
          id={headingId}
          className="m-0 type-h2 text-balance text-ink-heading sm:type-title lg:type-display"
        >
          {wordsOf(block, language, 'heading')}
        </h2>
        <p className="m-0 type-lead text-ink">{wordsOf(block, language, 'body')}</p>
      </div>
      <div className="min-h-[1040px] min-w-0 md:min-h-[900px] lg:min-h-[480px]">
        <Suspense fallback={null}>
          <TryCertificateSample
            sampleKey={block.id}
            language={language}
            personName={wordsOf(block, language, 'person_name')}
            programmeName={wordsOf(block, language, 'programme_name')}
            className={wordsOf(block, language, 'class_name')}
            teacherName={wordsOf(block, language, 'teacher_name')}
          />
        </Suspense>
      </div>
    </section>
  );
}
