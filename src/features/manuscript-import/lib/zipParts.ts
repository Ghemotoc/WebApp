/**
 * Opens a zip file part by part, counting as it goes (stories S1-E3-31 and S1-E3-32; Sam's points
 * 2 to 5).
 *
 * Word, OpenDocument and EPUB files are zip files, and a zip file can lie about its size. So each
 * part is counted while it is unpacked, with one count for the whole file, and the work stops at the
 * limit. A part is opened only when a reader asks for it by name: pictures, fonts, macros and zips
 * inside the zip never are.
 * Who calls it: manuscriptWorker.ts opens the file; readWordFile.ts (through unpackWordFile.ts),
 * readOpenDocument.ts and readEpub.ts ask for parts. What it calls: jszip.
 */
import JSZip from 'jszip';

import { MAXIMUM_PARTS, MAXIMUM_TEXT_BYTES } from './importLimits';
import { ManuscriptProblem } from './manuscriptFile';

/** What jszip's own stream offers; its types leave it out. */
interface PartStream {
  on(event: 'data', listener: (piece: Uint8Array) => void): PartStream;
  on(event: 'error' | 'end', listener: () => void): PartStream;
  pause(): PartStream;
  resume(): PartStream;
}

/** Puts the pieces of a part behind each other. */
function joinPieces(pieces: Uint8Array[], size: number): Uint8Array {
  const whole = new Uint8Array(size);
  let place = 0;
  for (const piece of pieces) {
    whole.set(piece, place);
    place += piece.length;
  }
  return whole;
}

/**
 * Unpacks one part and counts its bytes while they come out.
 *
 * @param file - the part
 * @param bytesLeft - how many bytes the whole file may still give
 * @returns the part's bytes
 */
function unpackPart(file: JSZip.JSZipObject, bytesLeft: number): Promise<Uint8Array> {
  return new Promise((resolve, reject) => {
    const pieces: Uint8Array[] = [];
    let size = 0;
    const stream = (
      file as unknown as { internalStream: (type: string) => PartStream }
    ).internalStream('uint8array');
    stream.on('data', (piece) => {
      size += piece.length;
      if (size > bytesLeft) {
        stream.pause();
        reject(new ManuscriptProblem('tooLong'));
        return;
      }
      pieces.push(piece);
    });
    stream.on('error', () => reject(new ManuscriptProblem('broken')));
    stream.on('end', () => resolve(joinPieces(pieces, size)));
    stream.resume();
  });
}

/** An opened zip file. */
export class ZipParts {
  /** The names of every part, in the file's order. */
  readonly names: string[];
  private bytesLeft = MAXIMUM_TEXT_BYTES;

  constructor(private readonly zip: JSZip) {
    this.names = Object.keys(zip.files);
  }

  /** Whether the file has a part with this name. */
  has(name: string): boolean {
    return this.zip.file(name) !== null;
  }

  /**
   * Unpacks a part.
   *
   * @param name - the part's name
   * @returns its bytes
   * @throws ManuscriptProblem 'broken' without such a part, 'tooLong' over the limit
   */
  async bytesOf(name: string): Promise<Uint8Array> {
    const file = this.zip.file(name);
    if (file === null) throw new ManuscriptProblem('broken');
    const bytes = await unpackPart(file, this.bytesLeft);
    this.bytesLeft -= bytes.length;
    return bytes;
  }

  /**
   * The text of a part. A part that defines its own names for text is refused, because a few such
   * names can grow into gigabytes; so is one that isn't UTF-8, because the check can't read it.
   *
   * @param name - the part's name
   * @returns its text
   * @throws ManuscriptProblem 'broken' or 'tooLong'
   */
  async textOf(name: string): Promise<string> {
    const text = new TextDecoder('utf-8', { fatal: true }).decode(await this.bytesOf(name));
    if (/<!ENTITY/i.test(text)) throw new ManuscriptProblem('broken');
    return text;
  }
}

/**
 * Opens a zip file without unpacking anything.
 *
 * @param bytes - the file
 * @returns its parts
 * @throws ManuscriptProblem 'password', 'broken', or 'tooLong' for too many parts
 */
export async function openZipParts(bytes: Uint8Array): Promise<ZipParts> {
  let zip: JSZip;
  try {
    zip = await JSZip.loadAsync(bytes);
  } catch (error) {
    const isLocked = error instanceof Error && /encrypted/i.test(error.message);
    throw new ManuscriptProblem(isLocked ? 'password' : 'broken');
  }
  const parts = new ZipParts(zip);
  if (parts.names.length > MAXIMUM_PARTS) throw new ManuscriptProblem('tooLong');
  return parts;
}
