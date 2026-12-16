/**
 * Tests for an official national anthem's flag on its cover (story ANTHEM-FLAGS-1; Robert's
 * thread, 16 Dec 2026, board B24): only a country we hold a flag file for, our own copy, in its
 * own shape, and a long title wins.
 */
import { render } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import {
  anthemCoverColour,
  anthemFlagAddress,
  anthemFlagRatio,
  anthemFlagRatios,
  hasAnthemFlag,
} from '@/lib/anthemFlags';
import { coverFlagRoom } from '@/lib/cover-title';

import { resolveCoverChoice, designsForRow, coverLookOf } from './automaticCover';
import { DrawnCover } from './DrawnCover';

const anthem = {
  id: '00000000-0000-0000-0000-000000000536',
  coverKind: 'automatic' as const,
  drawnCover: null,
};

describe('anthem flags', () => {
  it('knows the flags we hold, Kosovo and Palestine included', () => {
    expect(hasAnthemFlag('RO')).toBe(true);
    expect(hasAnthemFlag('ro')).toBe(true);
    expect(hasAnthemFlag('GB')).toBe(true);
    // Robert, 16 Dec 2026, 19:42 UTC: Palestine and Kosovo go in; Afghanistan takes the Republic's
    // anthem and flag, never the Taliban's.
    expect(hasAnthemFlag('PS')).toBe(true);
    expect(hasAnthemFlag('XK')).toBe(true);
    expect(hasAnthemFlag('AF')).toBe(true);
    expect(hasAnthemFlag('ZZ')).toBe(false);
    expect(hasAnthemFlag(null)).toBe(false);
  });

  it('serves the flag from this site, never from Wikimedia Commons', () => {
    expect(anthemFlagAddress('RO')).toBe('/flags/ro.svg');
  });

  it('gives every flag a cover colour, the one nearest its main colour', () => {
    // Robert, 16 Dec 2026, 20:15 UTC, with DESIGN's examples: Romania blue, Sweden sky, Ireland
    // and Brazil green, Uganda yellow, Switzerland coral; Afghanistan's Republic flag green.
    expect(anthemCoverColour('RO')).toBe('blue');
    expect(anthemCoverColour('se')).toBe('sky');
    expect(anthemCoverColour('IE')).toBe('green');
    expect(anthemCoverColour('BR')).toBe('green');
    expect(anthemCoverColour('UG')).toBe('yellow');
    expect(anthemCoverColour('CH')).toBe('coral');
    expect(anthemCoverColour('AF')).toBe('green');
    expect(anthemCoverColour('ZZ')).toBeNull();
    // Every flag file has its colour, and no code matches across two codes ("OA" in "AOAM").
    for (const code of Object.keys(anthemFlagRatios))
      expect(anthemCoverColour(code)).not.toBeNull();
    expect(anthemCoverColour('OA')).toBeNull();
  });

  it('draws an anthem cover in its flag’s colour instead of the colour from its ID', () => {
    const look = coverLookOf({ ...anthem, anthemFlag: 'ro' });
    expect(look.background).toBe('blue');
    expect(look.design).toBe('blue');
    expect(resolveCoverChoice({ ...anthem, anthemFlag: 'ro' }).background).toBe('blue');
    expect(designsForRow([{ ...anthem, anthemFlag: 'se' }])[0]?.background).toBe('sky');
    expect(coverLookOf(anthem).background).toBeUndefined();
  });

  it('keeps each flag’s own shape', () => {
    expect(anthemFlagRatio('CH')).toBe(1);
    expect(anthemFlagRatio('NP')).toBeLessThan(1);
    expect(anthemFlagRatio('RO')).toBe(1.5);
  });

  it('gives an official national anthem’s cover its flag, and no other story one', () => {
    expect(coverLookOf({ ...anthem, drawnCover: null, anthemFlag: 'ro' }).flag).toBe('RO');
    expect(coverLookOf({ ...anthem, drawnCover: null, anthemFlag: null }).flag).toBeUndefined();
    expect(coverLookOf({ ...anthem, drawnCover: null, anthemFlag: 'ZZ' }).flag).toBeUndefined();
    expect(resolveCoverChoice({ ...anthem, drawnCover: null, anthemFlag: 'FR' }).flag).toBe('FR');
    const [row] = designsForRow([{ ...anthem, drawnCover: null, anthemFlag: 'SE' }]);
    expect(row?.flag).toBe('SE');
  });

  it('draws the flag as decoration under the words', () => {
    const choice = resolveCoverChoice({ ...anthem, drawnCover: null, anthemFlag: 'RO' });
    const { container } = render(
      <DrawnCover
        title="Deșteaptă-te, române!"
        penName="Andrei Mureșanu"
        choice={choice}
        size="card"
      />,
    );
    const flag = container.querySelector('.cover-flag');
    expect(flag).not.toBeNull();
    expect(flag).toHaveAttribute('aria-hidden', 'true');
    expect(flag).toHaveAttribute('data-flag-room', 'full');
    expect(container.querySelector('.cover-flag img')).toHaveAttribute('src', '/flags/ro.svg');
  });

  it('lets a long title win: the flag narrows, then goes', () => {
    expect(coverFlagRoom('La Marseillaise', 'label', 'reading')).toBe('full');
    const longer =
      'Himno Nacional de la República Bolivariana de Venezuela, Gloria al Bravo Pueblo';
    expect(coverFlagRoom(longer, 'label', 'reading', 'Vicente Salias')).not.toBe('full');
    const longest =
      'An anthem whose title runs on and on, line after line, past every place the label could ' +
      'ever hold it, so that the words reach down to the foot of the cover';
    expect(coverFlagRoom(longest, 'label', 'reading', 'Unknown lyricist')).toBe('none');
  });

  it('draws no flag on a story that isn’t an anthem', () => {
    const choice = resolveCoverChoice({ ...anthem, drawnCover: null });
    const { container } = render(<DrawnCover title="Zori" choice={choice} size="card" />);
    expect(container.querySelector('.cover-flag')).toBeNull();
  });
});
