/**
 * Reads the live writing guides as a page needs them (story S1-E5-42): every guide as a card, or
 * one guide in full. Before, each page read every guide in full, up to 290,000 characters.
 *
 * Who calls it: useGuides, useGuide and useGuideAhead, through the website's cache
 * (src/features/website/hooks/useWebsiteContent.ts).
 * What it calls next: guide_cards() and guide_by_address() in …_s1_e5_42_guide_cards_and_one_guide.sql,
 * which return only live guides, in the visitor's language or else whole in English (LOCALISE-2),
 * without the staff's review date.
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import {
  liveEntryFromRow,
  websiteErrorFrom,
  type LiveEntry,
  type Visitor,
} from '@/features/website/api/websiteContentStore';
import type { LiveQuestion } from '@/features/website/hooks/useWebsiteContent';

/**
 * Reads every live guide's card.
 *
 * @param client - the shared Supabase client
 * @param visitor - the country from the connection and the page's language
 * @returns the cards, their content not yet parsed
 * @throws WebsiteContentError when the database can't be reached
 */
async function readGuideCards(client: AppSupabaseClient, visitor: Visitor): Promise<LiveEntry[]> {
  const { data, error } = await client.rpc('guide_cards', {
    visitor_country: visitor.country ?? undefined,
    wanted_language: visitor.language,
  });
  if (error !== null) throw websiteErrorFrom(error);
  return data.map(liveEntryFromRow);
}

/** The question for every guide's card. */
export const guideCardsQuestion: LiveQuestion = { name: 'guide_cards', read: readGuideCards };

/**
 * The question for one guide.
 *
 * @param guideKey - the guide's address, such as "how-to-start-a-story"
 * @returns the question; its answer is one entry, or none when no live guide has this address
 */
export function guideQuestion(guideKey: string): LiveQuestion {
  return {
    name: `guide:${guideKey}`,
    read: async (client, visitor) => {
      const { data, error } = await client.rpc('guide_by_address', {
        guide_address: guideKey,
        visitor_country: visitor.country ?? undefined,
        wanted_language: visitor.language,
      });
      if (error !== null) throw websiteErrorFrom(error);
      return data.map(liveEntryFromRow);
    },
  };
}
