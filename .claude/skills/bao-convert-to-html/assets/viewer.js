// bao-convert-to-html viewer: a table of contents and a search box for a
// page crossnote exported. Folder mode also sets window.BAO_PAGES (every
// page's title and text), BAO_ROOT (the path back to the output root), and
// BAO_SELF (this page's path from it), which add a page list and search
// across pages. No network access, no dependency.
(function () {
  'use strict';

  var root = document.querySelector('.crossnote.markdown-preview') || document.body;
  var pages = window.BAO_PAGES || null;
  var base = window.BAO_ROOT || '';
  var self = window.BAO_SELF || '';

  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text) e.textContent = text;
    return e;
  }

  // style.less sets its colour tokens on the preview container, and the
  // sidebar sits outside it, so the tokens are copied up to <html>.
  var docStyle = document.documentElement.style;
  var rootStyle = getComputedStyle(root);
  ['canvas', 'surface', 'surface-strong', 'border', 'border-strong', 'ink', 'ink-soft'].forEach(function (t) {
    var v = rootStyle.getPropertyValue('--ds-' + t).trim();
    if (v) docStyle.setProperty('--ds-' + t, v);
  });
  // The accent is the note callout's hue, read from a hidden probe.
  var probe = el('div', 'callout');
  probe.setAttribute('data-callout', 'note');
  probe.hidden = true;
  root.appendChild(probe);
  var hue = getComputedStyle(probe).getPropertyValue('--callout-color').trim();
  root.removeChild(probe);
  if (hue) docStyle.setProperty('--bao-accent', 'rgb(' + hue + ')');

  // A frame around each table scrolls sideways, so no cell has to break a word.
  root.querySelectorAll('table').forEach(function (t) {
    if (t.closest('.callout')) return;
    var frame = el('div', 'bao-table');
    t.parentNode.insertBefore(frame, t);
    frame.appendChild(t);
    // A short header stays on one line, so its column is never squeezed narrower than it.
    t.querySelectorAll('th').forEach(function (th) {
      if (th.textContent.trim().length <= 24) th.classList.add('bao-nowrap');
    });
  });

  // Mermaid fits a diagram to its card, which shrinks the text of a wide one.
  // Below 85% of its drawn size the card scrolls sideways instead.
  // A chart of shapes and numbers still reads when small, so only text-heavy diagrams scroll.
  function keepLegible(svg) {
    if (/pie|xychart|quadrant|sankey|radar/i.test(svg.getAttribute('aria-roledescription') || '')) return;
    var box = svg.viewBox && svg.viewBox.baseVal;
    if (box && box.width) svg.style.minWidth = Math.round(box.width * 0.85) + 'px';
  }
  // Mermaid can replace the drawing more than once, so every new svg is handled.
  root.querySelectorAll('.mermaid').forEach(function (m) {
    var apply = function () {
      var svg = m.querySelector(':scope > svg');
      if (svg && !svg.style.minWidth) keepLegible(svg);
    };
    apply();
    new MutationObserver(apply).observe(m, { childList: true, subtree: true, attributes: true, attributeFilter: ['style'] });
  });

  // Lower-case and drop accents, so "cho khach" finds "chờ khách". map[i] is
  // the index in the source string of the i-th folded character.
  function fold(s) {
    var out = '';
    var map = [];
    for (var i = 0; i < s.length; i++) {
      var c = s[i].normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();
      if (c === 'đ') c = 'd';
      for (var k = 0; k < c.length; k++) {
        out += c[k];
        map.push(i);
      }
    }
    return { text: out, map: map };
  }

  // --- bar ------------------------------------------------------------------

  var side = el('aside', 'bao-side');
  var bar = el('div', 'bao-viewer-bar');
  var h1 = root.querySelector('h1');
  var title = el('div', 'bao-viewer-title', (h1 ? h1.textContent : document.title).trim());
  var search = el('div', 'bao-viewer-search');
  var toggle = el('button', 'bao-viewer-toggle', 'Contents');
  toggle.type = 'button';
  var input = el('input');
  input.type = 'search';
  input.placeholder = 'Search ( / )';
  input.setAttribute('aria-label', 'Search this page');
  var count = el('span', 'bao-viewer-count');
  count.setAttribute('aria-live', 'polite');
  var results = el('div', 'bao-viewer-results');
  results.hidden = true;
  search.appendChild(input);
  search.appendChild(count);
  bar.appendChild(title);
  bar.appendChild(search);
  bar.appendChild(toggle);
  bar.appendChild(results);
  side.appendChild(bar);
  document.body.insertBefore(side, document.body.firstChild);

  // --- table of contents ----------------------------------------------------

  var toc = el('nav', 'bao-viewer-toc');
  toc.setAttribute('aria-label', 'Contents');
  var links = [];

  if (pages && pages.length > 1) {
    var list = el('details');
    list.open = pages.length <= 30;
    list.appendChild(el('summary', null, 'Pages'));
    pages
      .slice()
      .sort(function (a, b) { return a.p.localeCompare(b.p); })
      .forEach(function (p) {
        var a = el('a', null, p.t || p.p);
        a.href = base + p.p;
        a.title = p.p;
        if (p.p === self) a.className = 'bao-active';
        list.appendChild(a);
      });
    toc.appendChild(list);
  }

  var headings = root.querySelectorAll('h1[id], h2[id], h3[id]');
  if (headings.length) {
    var onPage = el('details');
    onPage.open = true;
    onPage.appendChild(el('summary', null, 'On this page'));
    headings.forEach(function (h) {
      var a = el('a', 'bao-l' + h.tagName.charAt(1), h.textContent.trim());
      a.href = '#' + h.id;
      links.push({ a: a, h: h });
      onPage.appendChild(a);
    });
    toc.appendChild(onPage);
  }

  if (toc.childNodes.length) side.appendChild(toc);
  else toggle.hidden = true;

  toggle.addEventListener('click', function () {
    toc.classList.toggle('bao-open');
  });
  toc.addEventListener('click', function (ev) {
    if (ev.target.tagName === 'A') toc.classList.remove('bao-open');
  });

  if (links.length && 'IntersectionObserver' in window) {
    var observer = new IntersectionObserver(
      function (entries) {
        entries.forEach(function (entry) {
          if (!entry.isIntersecting) return;
          links.forEach(function (l) {
            l.a.classList.toggle('bao-active', l.h === entry.target);
          });
        });
      },
      { rootMargin: '0px 0px -70% 0px' }
    );
    links.forEach(function (l) { observer.observe(l.h); });
  }

  // --- search ---------------------------------------------------------------

  // List items and table rows are what a search filters: a dashboard or a
  // findings list shrinks to the rows that match. Prose is only highlighted.
  var rows = root.querySelectorAll('li, tbody tr');
  var matches = [];
  var current = -1;
  var canHighlight = typeof CSS !== 'undefined' && CSS.highlights && typeof Highlight !== 'undefined';

  function textNodes() {
    var walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT, {
      acceptNode: function (n) {
        var p = n.parentElement;
        // A Mermaid block holds its source until the diagram renders, which
        // can finish after a ?q= search ran. Diagrams are skipped either way.
        if (!p || p.closest('script, style, svg, .mermaid, .bao-side')) {
          return NodeFilter.FILTER_REJECT;
        }
        return NodeFilter.FILTER_ACCEPT;
      }
    });
    var nodes = [];
    while (walker.nextNode()) nodes.push(walker.currentNode);
    return nodes;
  }

  function snippet(text, q) {
    var f = fold(text);
    var i = f.text.indexOf(q);
    if (i < 0) return '';
    var start = Math.max(0, f.map[i] - 40);
    var end = Math.min(text.length, f.map[i + q.length - 1] + 60);
    return (start > 0 ? '…' : '') + text.slice(start, end) + (end < text.length ? '…' : '');
  }

  function showCurrent() {
    if (!matches.length) return;
    var r = matches[current];
    var details = r.startContainer.parentElement.closest('details');
    if (details) details.open = true;
    if (canHighlight) CSS.highlights.set('bao-current', new Highlight(r));
    r.startContainer.parentElement.scrollIntoView({ block: 'center' });
    count.textContent = (current + 1) + ' / ' + matches.length;
  }

  function apply(raw) {
    var q = fold(raw.trim()).text;
    matches = [];
    current = -1;
    if (canHighlight) {
      CSS.highlights.delete('bao-match');
      CSS.highlights.delete('bao-current');
    }
    rows.forEach(function (r) { r.classList.remove('bao-hide'); });
    results.hidden = true;
    results.textContent = '';
    if (!q) {
      count.textContent = '';
      return;
    }

    rows.forEach(function (r) {
      if (fold(r.textContent).text.indexOf(q) < 0) r.classList.add('bao-hide');
    });

    textNodes().forEach(function (node) {
      if (node.parentElement.closest('.bao-hide')) return;
      var f = fold(node.data);
      var at = f.text.indexOf(q);
      while (at >= 0) {
        var range = document.createRange();
        range.setStart(node, f.map[at]);
        range.setEnd(node, f.map[at + q.length - 1] + 1);
        matches.push(range);
        at = f.text.indexOf(q, at + q.length);
      }
    });

    if (canHighlight && matches.length) {
      var all = new Highlight();
      matches.forEach(function (r) { all.add(r); });
      CSS.highlights.set('bao-match', all);
    }
    count.textContent = matches.length ? matches.length + ' found' : 'No match';

    if (pages) {
      var hits = pages.filter(function (p) {
        return p.p !== self && fold(p.t + ' ' + p.x).text.indexOf(q) >= 0;
      });
      if (hits.length) {
        results.appendChild(el('strong', null, 'Other pages (' + hits.length + ')'));
        hits.slice(0, 20).forEach(function (p) {
          var a = el('a', null, p.t || p.p);
          a.href = base + p.p + '?q=' + encodeURIComponent(raw.trim());
          a.appendChild(el('small', null, snippet(p.x, q)));
          results.appendChild(a);
        });
        results.hidden = false;
      }
    }
  }

  var timer = null;
  input.addEventListener('input', function () {
    clearTimeout(timer);
    timer = setTimeout(function () { apply(input.value); }, 120);
  });

  input.addEventListener('keydown', function (ev) {
    if (ev.key === 'Enter' && matches.length) {
      ev.preventDefault();
      current = (current + (ev.shiftKey ? matches.length - 1 : 1)) % matches.length;
      showCurrent();
    } else if (ev.key === 'Escape') {
      input.value = '';
      apply('');
      input.blur();
    }
  });

  document.addEventListener('keydown', function (ev) {
    var t = ev.target;
    var typing = t && (t.tagName === 'INPUT' || t.tagName === 'TEXTAREA' || t.isContentEditable);
    if (ev.key === '/' && !typing) {
      ev.preventDefault();
      input.focus();
    }
  });

  document.addEventListener('click', function (ev) {
    if (!side.contains(ev.target)) results.hidden = true;
  });

  // A link from another page's search result carries the query in ?q=.
  var initial = new URLSearchParams(location.search).get('q');
  if (initial) {
    input.value = initial;
    apply(initial);
    if (matches.length) {
      current = 0;
      showCurrent();
    }
  }
})();
