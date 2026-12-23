/**
 * Which chosen files are refused before they are prepared (S1-E3-19: a phone's photo is often over
 * 5 MB, and its prepared copy is much smaller, so it may be picked).
 */
import { describe, expect, it } from 'vitest';

import { checkPictureFile, PictureUploadError } from './pictureUploads';

/** A file that says it has a size, without holding that many bytes. */
function fileOf(megabytes: number, type = 'image/jpeg'): File {
  const file = new File(['x'], 'photo', { type });
  Object.defineProperty(file, 'size', { value: megabytes * 1024 * 1024 });
  return file;
}

/** The reason a file is refused, or null. */
function refusalOf(file: File): string | null {
  try {
    checkPictureFile(file);
    return null;
  } catch (error) {
    return error instanceof PictureUploadError ? error.failure : 'another error';
  }
}

describe('checkPictureFile', () => {
  it('takes a phone photo of 12 MB', () => {
    expect(refusalOf(fileOf(12))).toBeNull();
  });

  it('refuses a file over 25 MB', () => {
    expect(refusalOf(fileOf(26))).toBe('too_big');
  });

  it('refuses a type the buckets don’t take', () => {
    expect(refusalOf(fileOf(1, 'image/gif'))).toBe('wrong_type');
  });
});
