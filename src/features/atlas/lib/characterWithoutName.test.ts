/** Tests the character that waits for a name while the writer looks at the names (S1-E21-10). */
import { afterEach, describe, expect, it } from 'vitest';

import {
  characterWithoutNameKey,
  forgetCharacterWithoutName,
  readCharacterWithoutName,
  rememberCharacterWithoutName,
} from './characterWithoutName';

describe('the character that waits for a name', () => {
  afterEach(() => sessionStorage.clear());

  it('is found again until it is forgotten', () => {
    const character = { storySlug: 'the-mill', characterId: 'c1' };
    rememberCharacterWithoutName(character);
    expect(readCharacterWithoutName()).toEqual(character);
    forgetCharacterWithoutName();
    expect(readCharacterWithoutName()).toBeNull();
  });

  it.each(['not json', '[]', '{"storySlug":1}'])('is nobody when the tab holds %s', (value) => {
    sessionStorage.setItem(characterWithoutNameKey, value);
    expect(readCharacterWithoutName()).toBeNull();
  });
});
