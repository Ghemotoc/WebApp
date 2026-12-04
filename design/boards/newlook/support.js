/*
 * A small preview runtime for the new-look boards in this folder (bundle NEWLOOK-0).
 *
 * Why it exists: every board is a template drawn for the design canvas, whose own runtime fills
 * in the placeholders ({{theme}}, {{faq0_d}}), shows or hides each <sc-if> block and makes the
 * "Live in Play" buttons work. That runtime belongs to the canvas and is not in this repository,
 * so without this file a board opened from disk shows raw placeholders, every state at once and
 * day colours on a night copy. This file does the same few jobs, so a board opened in a browser
 * from design/boards/newlook/ looks and acts as it does on the canvas.
 *
 * Who calls it: each board's <head> loads "./support.js". It is a design reference tool only:
 * the app never imports it (design/boards/newlook/README.md).
 *
 * What it does, in order:
 *   1. Defines DCLogic, the small base class each board's script extends (props, state, setState).
 *   2. Reads the board's <script type="text/x-dc">: its default props and its Component class.
 *   3. Keeps the <x-dc> markup as the template, then on every render fills the placeholders with
 *      the Component's renderVals() and turns onClick="{{t_key}}" into a click handler.
 *   4. Keeps an <sc-if> block when its value is true and removes it otherwise.
 *   5. Moves the board's <helmet> contents (the font link and a style tag) into <head>, once.
 */
(function previewRuntime() {
  'use strict';

  /**
   * The base class each board's Component extends. It holds the props (the board's defaults,
   * such as theme "night") and the Play state, and re-renders the board when the state changes.
   */
  class DCLogic {
    constructor(props, onChange) {
      this.props = props;
      this.state = {};
      this.onChange = onChange;
    }

    /** Merges a change into the state, then draws the board again. */
    setState(change) {
      this.state = Object.assign({}, this.state, change);
      this.onChange();
    }
  }
  window.DCLogic = DCLogic;

  /** Reads each prop's default from the board's data-props, for example { theme: 'night' }. */
  function readDefaultProps(scriptElement) {
    const props = {};
    const declared = JSON.parse(scriptElement.getAttribute('data-props') || '{}');
    for (const name of Object.keys(declared)) {
      if (name.startsWith('$')) continue; // "$preview" is the canvas frame size, not a prop
      props[name] = declared[name].default;
    }
    return props;
  }

  /** Turns the board's script text into its Component class (the board's own code, run once). */
  function loadComponentClass(scriptElement) {
    const makeClass = new Function('DCLogic', scriptElement.textContent + '\nreturn Component;');
    return makeClass(DCLogic);
  }

  /**
   * Fills every {{name}} in the template. A function value (a Play toggle) becomes a numbered
   * data-dc-click attribute instead, so the click handler can find it after the HTML is drawn.
   */
  function fillTemplate(templateHtml, values, handlers) {
    const withHandlers = templateHtml.replace(/onclick="\{\{([^}]+)\}\}"/gi, function (match, name) {
      handlers.push(values[name]);
      return 'data-dc-click="' + (handlers.length - 1) + '"';
    });
    return withHandlers.replace(/\{\{([^}]+)\}\}/g, function (match, name) {
      if (name === 'true' || name === 'false') return name; // literal words the canvas leaves
      return name in values ? String(values[name]) : '';
    });
  }

  /** Keeps a shown <sc-if> as an invisible wrapper and removes a hidden one with all it holds. */
  function applyConditions(root) {
    for (const block of Array.from(root.querySelectorAll('sc-if'))) {
      if (block.getAttribute('value') === 'true') {
        block.style.display = 'contents';
      } else {
        block.remove();
      }
    }
  }

  /** Moves the board's <helmet> contents (fonts and a style tag) into <head>, once. */
  function moveHelmetToHead(root) {
    const helmet = root.querySelector('helmet');
    if (!helmet) return;
    for (const child of Array.from(helmet.children)) document.head.appendChild(child);
    helmet.remove();
  }

  /** Starts the board: reads the script and template, draws it and listens for Play clicks. */
  function start() {
    const scriptElement = document.querySelector('script[type="text/x-dc"]');
    const boardRoot = document.querySelector('x-dc');
    if (!scriptElement || !boardRoot) return; // not a board: nothing to do

    moveHelmetToHead(boardRoot);
    boardRoot.style.display = 'block';
    const templateHtml = boardRoot.innerHTML;
    const Component = loadComponentClass(scriptElement);
    let handlers = [];

    // Draw the board from the current props and state; setState calls this again.
    const component = new Component(readDefaultProps(scriptElement), function draw() {
      handlers = [];
      boardRoot.innerHTML = fillTemplate(templateHtml, component.renderVals(), handlers);
      applyConditions(boardRoot);
    });
    component.onChange();

    // One listener for every Play control: run the toggle the clicked element carries.
    boardRoot.addEventListener('click', function (event) {
      const control = event.target.closest('[data-dc-click]');
      if (!control) return;
      event.preventDefault();
      const handler = handlers[Number(control.getAttribute('data-dc-click'))];
      if (typeof handler === 'function') handler();
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
