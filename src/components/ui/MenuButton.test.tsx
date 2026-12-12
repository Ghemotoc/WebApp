/**
 * Tests for MenuButton's hover opening and its focus without scrolling (BUGS, Robert,
 * 12 Dec 2026: the top bar's menus open on hover, and clicking them no longer scrolls the page).
 * Proves: a mouse resting on the button opens the menu without moving the focus, leaving closes
 * it after a short wait, a click pins a hover-opened menu, touch doesn't open it by hovering, and
 * opening by click focuses the first item with preventScroll.
 * Who runs it: `npm test` (Vitest).
 */
import { act, fireEvent, screen } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { MenuButton } from './MenuButton';
import { closeDelayMs } from './useHoverMenu';

/** Draws one Read menu with two links, opening on hover. */
function drawMenu() {
  const element = (
    <MenuButton
      label="Read"
      isLabelTheButtonName
      opensOnHover
      triggerClassName=""
      items={[
        { key: 'discover', label: 'Discover', to: '/discover' },
        { key: 'classics', label: 'Classics', to: '/classics' },
      ]}
    >
      Read
    </MenuButton>
  );
  const router = createMemoryRouter([{ path: '/', element }], { initialEntries: ['/'] });
  renderWithProviders(<RouterProvider router={router} />, 'en');
  return screen.getByRole('button', { name: 'Read' });
}

afterEach(() => {
  vi.useRealTimers();
  vi.restoreAllMocks();
});

describe('MenuButton with opensOnHover', () => {
  it('opens when a mouse rests on it, without moving the focus, and closes after it leaves', () => {
    vi.useFakeTimers();
    const button = drawMenu();
    const wrapper = button.parentElement as HTMLElement;
    fireEvent.pointerEnter(wrapper, { pointerType: 'mouse' });
    expect(screen.getByRole('menu', { name: 'Read' })).toBeInTheDocument();
    expect(screen.getByRole('menuitem', { name: 'Discover' })).not.toHaveFocus();

    fireEvent.pointerLeave(wrapper, { pointerType: 'mouse' });
    expect(screen.getByRole('menu', { name: 'Read' })).toBeInTheDocument();
    act(() => vi.advanceTimersByTime(closeDelayMs + 10));
    expect(screen.queryByRole('menu', { name: 'Read' })).not.toBeInTheDocument();
  });

  it('stays open after a click on a hover-opened menu, even when the mouse leaves', () => {
    vi.useFakeTimers();
    const button = drawMenu();
    const wrapper = button.parentElement as HTMLElement;
    fireEvent.pointerEnter(wrapper, { pointerType: 'mouse' });
    fireEvent.click(button);
    fireEvent.pointerLeave(wrapper, { pointerType: 'mouse' });
    act(() => vi.advanceTimersByTime(closeDelayMs + 10));
    expect(screen.getByRole('menu', { name: 'Read' })).toBeInTheDocument();
  });

  it('does not open when a finger passes over it', () => {
    const button = drawMenu();
    fireEvent.pointerEnter(button.parentElement as HTMLElement, { pointerType: 'touch' });
    expect(screen.queryByRole('menu', { name: 'Read' })).not.toBeInTheDocument();
  });

  it('focuses the first item without scrolling the page when opened by a click', () => {
    // jsdom draws no boxes, so the menu would see no shown items; give each element one box.
    vi.spyOn(HTMLElement.prototype, 'getClientRects').mockReturnValue([
      new DOMRect(0, 0, 10, 10),
    ] as unknown as DOMRectList);
    const focusSpy = vi.spyOn(HTMLElement.prototype, 'focus');
    const button = drawMenu();
    fireEvent.click(button);
    expect(screen.getByRole('menuitem', { name: 'Discover' })).toHaveFocus();
    expect(focusSpy).toHaveBeenCalledWith({ preventScroll: true });
  });
});
