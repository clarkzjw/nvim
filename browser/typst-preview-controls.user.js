// ==UserScript==
// @name         Tinymist document preview controls
// @namespace    local.nvim.typst-preview
// @version      1.0.1
// @description  Page counts, page navigation, and zoom for Tinymist's live document preview.
// @match        http://127.0.0.1/*
// @match        http://localhost/*
// @run-at       document-idle
// @grant        none
// @sandbox      raw
// @inject-into  page
// @noframes
// ==/UserScript==

(() => {
  'use strict';

  function install() {
    const container = document.getElementById('typst-container');
    const app = document.getElementById('typst-app');
    const viewport = document.getElementById('typst-container-main');
    if (!container || !app || !viewport) return false;
    if (document.getElementById('tinymist-document-controls')) return true;

    const style = document.createElement('style');
    style.textContent = `
      #tinymist-document-controls {
        display: flex; flex: 0 0 auto; align-items: center; justify-content: center;
        flex-wrap: wrap; gap: 8px; padding: 8px 12px; box-sizing: border-box;
        background: #24262b; color: #f4f4f5; border-bottom: 1px solid #555;
        font: 14px/1.4 system-ui, sans-serif; cursor: default; z-index: 10;
      }
      #tinymist-document-controls[hidden] { display: none !important; }
      #tinymist-document-controls form {
        display: flex; align-items: center; gap: 8px; margin: 0;
      }
      #tinymist-document-controls button, #tinymist-document-controls input {
        box-sizing: border-box; min-height: 28px; border: 1px solid #666;
        border-radius: 4px; background: #353840; color: inherit; font: inherit;
      }
      #tinymist-document-controls button { padding: 2px 9px; cursor: pointer; }
      #tinymist-document-controls button:disabled { opacity: 0.4; cursor: default; }
      #tinymist-document-controls input { width: 5em; padding: 2px 5px; }
      #tinymist-document-controls input:focus-visible,
      #tinymist-document-controls button:focus-visible { outline: 2px solid #8ab4f8; }
      #tinymist-document-controls output { min-width: 4em; text-align: center; }
      #typst-container-main { min-height: 0; }
    `;
    document.head.append(style);

    const toolbar = document.createElement('div');
    toolbar.id = 'tinymist-document-controls';
    toolbar.setAttribute('role', 'region');
    toolbar.setAttribute('aria-label', 'Document preview controls');
    toolbar.innerHTML = `
      <button type="button" data-action="previous" title="Previous page" aria-label="Previous page">◀</button>
      <form>
        <label>Page <input type="number" min="1" value="1" aria-label="Page number"></label>
        <span>/ <span data-total>—</span></span>
        <button type="submit">Go</button>
      </form>
      <button type="button" data-action="next" title="Next page" aria-label="Next page">▶</button>
      <button type="button" data-action="zoom-out" title="Zoom out" aria-label="Zoom out">−</button>
      <output title="Zoom relative to fit width">100%</output>
      <button type="button" data-action="zoom-in" title="Zoom in" aria-label="Zoom in">+</button>
      <button type="button" data-action="fit">Fit width</button>
    `;
    container.prepend(toolbar);

    const pageInput = toolbar.querySelector('input');
    const totalLabel = toolbar.querySelector('[data-total]');
    const zoomLabel = toolbar.querySelector('output');
    const previous = toolbar.querySelector('[data-action="previous"]');
    const next = toolbar.querySelector('[data-action="next"]');

    // Use renderer metadata: counting visible SVG elements undercounts pages
    // when Tinymist's partial rendering is enabled.
    function getState() {
      const preview = container.documents?.find((doc) =>
        doc.impl?.hookedElem === app && doc.impl.moduleInitialized);
      const root = app.querySelector('.typst-doc');
      if (!preview || !root || !container.classList.contains('mode-doc')) return null;
      try {
        const pages = preview.kModule.retrievePagesInfo();
        if (!pages.length) return null;
        const position = container.currentPosition(root);
        const offset = preview.impl.renderMode === 'canvas' ? 1 : 0;
        const page = Math.min(pages.length, Math.max(1, (position?.page ?? (1 - offset)) + offset));
        return { preview, root, total: pages.length, page };
      } catch {
        // A renderer can be replaced while reconnecting or recompiling.
        return null;
      }
    }

    function refresh() {
      toolbar.hidden = !container.classList.contains('mode-doc');
      const state = getState();
      const enabled = state !== null;
      toolbar.querySelectorAll('input, button').forEach((control) => {
        control.disabled = !enabled;
      });
      totalLabel.textContent = state ? String(state.total) : '—';
      if (!state) return;
      pageInput.max = String(state.total);
      if (document.activeElement !== pageInput) pageInput.value = String(state.page);
      previous.disabled = state.page <= 1;
      next.disabled = state.page >= state.total;
      zoomLabel.value = `${Math.round(state.preview.impl.currentScaleRatio * 100)}%`;
    }

    function goToPage(page) {
      const state = getState();
      if (!state || !Number.isFinite(page)) return;
      page = Math.min(state.total, Math.max(1, Math.trunc(page)));
      // Keep Tinymist's own coordinates and source-navigation behavior.
      container.handleTypstLocation(state.root, page, 0, 0);
      pageInput.value = String(page);
      state.preview.addViewportChange();
    }

    function zoom(ratio) {
      const state = getState();
      if (!state) return;
      const impl = state.preview.impl;
      const oldRatio = impl.currentScaleRatio;
      const scrollTop = viewport.scrollTop;
      const scrollLeft = viewport.scrollLeft;
      impl.cachedDOMState = impl.retrieveDOMState();
      impl.currentScaleRatio = Math.min(4, Math.max(0.25, Math.round(ratio * 100) / 100));
      const fitWidth = impl.currentScaleRatio === 1;
      app.classList.toggle('hide-scrollbar-x', fitWidth);
      viewport.classList.toggle('hide-scrollbar-x', fitWidth);

      // Match Tinymist's native zoom handling, including scroll space reserved
      // before the asynchronous renderer catches up with the new scale.
      const height = Number.parseFloat(state.root.getAttribute('data-height'));
      if (Number.isFinite(height)) {
        app.style.height = `${Math.ceil(height * impl.getSvgScaleRatio()) * 2}px`;
      }
      const factor = impl.currentScaleRatio / oldRatio;
      viewport.scrollTop = scrollTop * factor;
      viewport.scrollLeft = scrollLeft * factor;
      state.preview.addViewportChange();
      refresh();
    }

    toolbar.querySelector('form').addEventListener('submit', (event) => {
      event.preventDefault();
      goToPage(pageInput.valueAsNumber);
      pageInput.blur();
    });
    toolbar.addEventListener('click', (event) => {
      const action = event.target.closest('button')?.dataset.action;
      const state = getState();
      if (!state) return;
      if (action === 'previous') goToPage(state.page - 1);
      if (action === 'next') goToPage(state.page + 1);
      if (action === 'zoom-out') zoom(state.preview.impl.currentScaleRatio - 0.1);
      if (action === 'zoom-in') zoom(state.preview.impl.currentScaleRatio + 0.1);
      if (action === 'fit') zoom(1);
    });
    // Native preview shortcuts must not consume keys while editing the page field.
    toolbar.addEventListener('keydown', (event) => event.stopPropagation());
    toolbar.addEventListener('dblclick', (event) => event.stopPropagation());
    viewport.addEventListener('scroll', refresh, { passive: true });
    window.setInterval(refresh, 500);
    refresh();
    return true;
  }

  // Only activate on Tinymist pages; ignore other services on localhost.
  if (install()) return;
  let attempts = 0;
  const startupTimer = window.setInterval(() => {
    if (install() || ++attempts >= 40) window.clearInterval(startupTimer);
  }, 250);
})();
