/**
 * Tests for planBlocks: the Plans page's cards and table are read from their lines the way the
 * database checks them (bundle PLANS-1, board A10b).
 */
import { describe, expect, it } from 'vitest';

import {
  parsePlanCards,
  parsePlanColumns,
  parsePlanFeature,
  parsePlanRows,
  planCellOf,
} from './planBlocks';

describe('parsePlanCards', () => {
  it('reads each card with its name, state, opening line and list', () => {
    const cards = parsePlanCards(
      '## Free | Open now\nRead and write\n\n## Pro | Coming soon | Everything in Free, plus:\nMore shelves\nMore stats',
    );
    expect(cards).toEqual([
      { name: 'Free', state: 'Open now', opening: '', lines: ['Read and write'] },
      {
        name: 'Pro',
        state: 'Coming soon',
        opening: 'Everything in Free, plus:',
        lines: ['More shelves', 'More stats'],
      },
    ]);
  });

  it('skips lines before the first card and a card with no name', () => {
    expect(parsePlanCards('stray line\n##  | Open\nlost\n## Free\nRead')).toEqual([
      { name: 'Free', state: '', opening: '', lines: ['Read'] },
    ]);
  });
});

describe('parsePlanColumns', () => {
  it('reads one plan per line and skips a line with no name', () => {
    expect(parsePlanColumns('Free | Open now\n | nothing\nPremium | In the tryout')).toEqual([
      { name: 'Free', state: 'Open now' },
      { name: 'Premium', state: 'In the tryout' },
    ]);
  });
});

describe('planCellOf', () => {
  it('draws ✓ and yes as a tick, ✗ and no as a grey cross and anything else as words', () => {
    expect(planCellOf('✓')).toEqual({ kind: 'yes' });
    expect(planCellOf('Yes')).toEqual({ kind: 'yes' });
    expect(planCellOf('✗')).toEqual({ kind: 'no' });
    expect(planCellOf('nu')).toEqual({ kind: 'no' });
    expect(planCellOf('No limit')).toEqual({ kind: 'words', words: 'No limit' });
  });
});

describe('parsePlanFeature', () => {
  it('reads a feature with an optional tip after its values', () => {
    expect(
      parsePlanFeature('Atlas | Beside the draft | Some | More | All | Parts: Cast', 3),
    ).toEqual({
      name: 'Atlas',
      benefit: 'Beside the draft',
      cells: [
        { kind: 'words', words: 'Some' },
        { kind: 'words', words: 'More' },
        { kind: 'words', words: 'All' },
      ],
      tip: 'Parts: Cast',
    });
  });

  it('refuses a feature with a value missing or too many parts', () => {
    expect(parsePlanFeature('No ads | Nothing between | ✗ | ✓', 3)).toBeNull();
    expect(parsePlanFeature('No ads | Nothing between | ✗ |  | ✓', 3)).toBeNull();
    expect(parsePlanFeature('No ads | a | ✗ | ✗ | ✓ | tip | extra', 3)).toBeNull();
  });
});

describe('parsePlanRows', () => {
  it('puts each feature in its group and leaves out an empty group', () => {
    const groups = parsePlanRows(
      'Loose | Before any group | ✓ | ✓\n# Reading\nRead aloud | Listen | ✓ | ✓\nbroken line\n# Empty',
      2,
    );
    expect(groups.map((group) => group.name)).toEqual(['', 'Reading']);
    expect(groups[1]?.features.map((feature) => feature.name)).toEqual(['Read aloud']);
  });
});
