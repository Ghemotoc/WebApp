/**
 * What every part of the guide form receives (story GUIDES-4).
 *
 * Who uses it: GuideBasicsFields, GuideStepsFields and GuideExtrasFields, filled by GuideForm.
 */
import type { SelectOption } from '@/components/ui/Select';
import type { GuideContent } from '@/schemas/guides';

/** The choices the drop-downs offer: live or drafted areas, authors and other guides. */
export interface GuideChoices {
  areas: SelectOption[];
  authors: SelectOption[];
  guides: SelectOption[];
}

/** What a part of the guide form needs. */
export interface GuideFieldsProps {
  guide: GuideContent;
  /** The language the guide is written in. */
  language: string;
  labelOf: (path: string) => string;
  /** The problem the database named for a field, or null. */
  problemOf: (path: string) => string | null;
  onChange: (next: GuideContent) => void;
  /**
   * The English guide a translation follows, or null for a guide in English (and for a translation
   * without one). With it, the steps, blocks and settings are the English ones (S1-E11-125).
   */
  englishGuide: GuideContent | null;
  choices: GuideChoices;
}
