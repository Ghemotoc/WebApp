/**
 * Takes a file dropped anywhere on the page (story S1-E3-31, board D24).
 *
 * On the other steps a dropped file is ignored. Without this, the browser would open the file in
 * place of the page, and the reviewed chapters would be lost.
 * Who calls it: ImportManuscriptPage.
 */
import { useEffect, useEffectEvent, useState } from 'react';

/** Whether files are being dragged, and not a link or a piece of text. */
function holdsFiles(event: DragEvent): boolean {
  return event.dataTransfer?.types.includes('Files') ?? false;
}

/**
 * Listens to the whole window.
 *
 * @param onFile - called with the first dropped file; null while no file is wanted
 * @returns true while a file is held over the page and would be taken
 */
export function useFileDrop(onFile: ((file: File) => void) | null): boolean {
  const [isOver, setIsOver] = useState(false);
  const takeFile = useEffectEvent((file: File) => onFile?.(file));
  useEffect(() => {
    const hold = (event: DragEvent) => {
      if (!holdsFiles(event)) return;
      event.preventDefault();
      setIsOver(true);
    };
    const leave = (event: DragEvent) => {
      // Moving between two elements also fires this; only leaving the window has no target.
      if (event.relatedTarget === null) setIsOver(false);
    };
    const drop = (event: DragEvent) => {
      if (!holdsFiles(event)) return;
      event.preventDefault();
      setIsOver(false);
      const file = event.dataTransfer?.files[0];
      if (file !== undefined) takeFile(file);
    };
    window.addEventListener('dragover', hold);
    window.addEventListener('dragleave', leave);
    window.addEventListener('drop', drop);
    return () => {
      window.removeEventListener('dragover', hold);
      window.removeEventListener('dragleave', leave);
      window.removeEventListener('drop', drop);
    };
  }, []);
  return isOver && onFile !== null;
}
