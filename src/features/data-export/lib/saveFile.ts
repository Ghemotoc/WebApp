/**
 * Hands a finished file to the browser's downloads (S1-E13-05; moved here for S1-E13-10).
 *
 * Who calls it: useStoryDownload.ts, and useAccountCopy.ts (src/features/account-copy/). What it calls:
 * only the browser. A file of its own, so a page can save a file without loading the Word libraries.
 */

/** A file made in the browser. */
export interface FinishedFile {
  fileName: string;
  blob: Blob;
}

/**
 * Saves the file, then lets the memory go.
 *
 * @param file - the finished file
 */
export function saveFile(file: FinishedFile): void {
  const url = URL.createObjectURL(file.blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = file.fileName;
  link.click();
  URL.revokeObjectURL(url);
}
