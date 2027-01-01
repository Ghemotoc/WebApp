/**
 * The parts that make a guide's exercise a challenge (story S1-E11-126; board A13n-Guide, .ch): the
 * rules, and "See how I did it" with a sample that is closed at first. Each shows only when the guide
 * has it, so an exercise written before them looks as it did.
 *
 * Who shows them: GuideTryIt (both) and GuideExerciseNote (the rules, above a new draft).
 * What they call: GuideWords.
 */
import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { cn } from '@/lib/utils';
import type { GuideTryIt } from '@/schemas/guides';

import { useGuidePageTranslation } from '../registerGuidePageTranslations';
import { GuideWords } from './blocks/GuideWords';

/** What the rules need. */
interface ChallengeRulesProps {
  rules: readonly string[];
  language: string;
  /** True on the exercise's dark band, where each rule has a lighter box. */
  isOnBand?: boolean;
}

/**
 * The rules, each in its own box.
 *
 * @param props.rules - the rules, in order
 * @param props.language - the guide's language
 * @param props.isOnBand - true on the dark band
 * @returns the list
 */
export function ChallengeRules({ rules, language, isOnBand = false }: ChallengeRulesProps) {
  const { t } = useGuidePageTranslation();
  return (
    <ul aria-label={t('guidePage.rules')} className="m-0 flex min-w-0 list-none flex-col gap-3 p-0">
      {rules.map((rule, index) => (
        <li
          key={`${index}-${rule}`}
          className={cn(
            'rounded-field px-5 py-4',
            isOnBand ? 'bg-on-footer/12 font-semibold' : 'bg-surface-inner',
          )}
        >
          <GuideWords markdown={rule} language={language} look="plain" />
        </li>
      ))}
    </ul>
  );
}

/**
 * "See how I did it": a sample answer and why it works.
 *
 * @param props.tryIt - the exercise
 * @param props.language - the guide's language
 * @returns the closed box, or nothing without a sample
 */
export function ChallengeSample({ tryIt, language }: { tryIt: GuideTryIt; language: string }) {
  const { t } = useGuidePageTranslation();
  if (!tryIt.sample) return null;
  return (
    <details className="group">
      <summary className="inline-flex min-h-11 cursor-pointer list-none items-center gap-2 type-label text-on-footer underline underline-offset-4 [&::-webkit-details-marker]:hidden">
        {t('guidePage.seeSample')}
        <ChevronDownIcon
          aria-hidden="true"
          size={16}
          className="shrink-0 transition-transform group-open:rotate-180 motion-reduce:transition-none"
        />
      </summary>
      <div className="flex flex-col gap-6 pt-4">
        <GuideWords markdown={tryIt.sample} language={language} look="story" />
        {tryIt.explanation && (
          <GuideWords markdown={tryIt.explanation} language={language} look="plain" />
        )}
      </div>
    </details>
  );
}
