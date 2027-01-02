/**
 * useLandingPassage: the passage beside the landing's title, and "Another passage" (NEWLOOK-3b,
 * board A02).
 *
 * Who calls it: LandingPassagePanel, and the Classics page's passage card (board A18, NEWLOOK-4e),
 * which asks for the language its chips picked, and FirstChapterPaper on landing pages, which asks for
 * an opening. What it calls: api/landingPassage.ts. The passage changes
 * only when the visitor asks for another or opens the page again (Robert, 3 Dec 2026: the hero
 * passage is random per visit and changes only on refresh), so it is never refetched on its own.
 */
import { useQuery } from '@tanstack/react-query';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { getSupabaseClient } from '@/lib/supabase';

import { fetchLandingPassage, type LandingPassage, type PassagePlace } from '../api/landingPassage';

/** What the panel gets. */
export interface LandingPassageState {
  /** The passage, or null while it loads, when none fits or when the read failed. */
  passage: LandingPassage | null;
  /** True while the first passage loads. */
  isLoading: boolean;
  /** Asks for a passage from another story. */
  showAnother: () => void;
}

/**
 * Follows the passage shown now.
 *
 * @param wantedLanguage - the language of the classic to quote ('ro', 'en', …); left out, the
 *   interface language
 * @param place - where the passage comes from: any chapter of a classic unless told 'opening', or
 *   'game' on the home page, where each passage after the first can be a member's (S1-E11-114)
 * @returns the passage, whether it is loading, and showAnother()
 */
export function useLandingPassage(
  wantedLanguage?: string,
  place: PassagePlace = 'anywhere',
): LandingPassageState {
  const { i18n } = useTranslation();
  const language = wantedLanguage ?? i18n.resolvedLanguage ?? 'en';
  // Step 1: which passage this is (0 for the first); each press of "Another passage" adds one,
  // and remembers the story shown, so the next one comes from elsewhere.
  const [turn, setTurn] = useState(0);
  const [skipSlug, setSkipSlug] = useState<string | null>(null);
  const read = useQuery<LandingPassage | null>({
    queryKey: ['landing-passage', place, language, turn],
    staleTime: Infinity,
    refetchOnWindowFocus: false,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      // The first passage of the game is a classic's, as in the page the server sends.
      const placeNow = place === 'game' && turn === 0 ? 'anywhere' : place;
      return fetchLandingPassage(client, { language, skipSlug, place: placeNow });
    },
    // Keep the passage on screen while the next one loads, so the panel never jumps.
    placeholderData: (previous) => previous,
  });
  const passage = read.data ?? null;
  return {
    passage,
    isLoading: read.isPending,
    showAnother: () => {
      setSkipSlug(passage?.storySlug ?? null);
      setTurn((current) => current + 1);
    },
  };
}
