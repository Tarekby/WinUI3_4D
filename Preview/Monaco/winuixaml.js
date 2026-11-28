// Éditeur XAML de l'aperçu WinUI for Delphi : Monaco dans le WebView2 de XamlPreview.exe.
// L'aperçu (Delphi) appelle xk.* par ExecuteScriptAsync ; la page lui répond par
// window.chrome.webview.postMessage({ type, ... }).
//   ready              Monaco est chargé
//   text  { text, ver, base }   le texte a changé (frappe) : ver = version locale (+1 à
//                      chaque frappe), base = dernière version de l'hôte appliquée
// Synchronisation versionnée (voir WinUI.Xaml.Ipc) : xk.setText(texte, version, accusé,
// forcer) n'est appliqué que si l'accusé (dernière version locale traitée par l'hôte)
// couvre toutes les frappes ; sinon la frappe en route est plus récente et l'hôte
// répondra après l'avoir traitée. Plus aucune fenêtre de temps.
//   caret { line, col } le curseur a bougé (sélection de l'élément dans l'aperçu)
//   save               Ctrl+S
//   complete { id, before, after }   propositions au curseur (réponse : xk.completion)
(function () {
  'use strict';
  const host = window.chrome && window.chrome.webview;
  let editor = null, model = null;
  let applying = false;          // modification venue de l'aperçu : pas de renvoi
  let ver = 0;                   // version locale : nombre de frappes envoyées
  let base = 0;                  // dernière version de l'hôte appliquée
  let nextId = 0;
  const pending = new Map();     // demandes de complétion en attente
  let caretTimer = 0;
  let actions = [];              // commandes de l'hôte dans le menu contextuel

  function post(msg) { if (host) host.postMessage(msg); }

  // Le menu contextuel (fixedOverflowWidgets) est placé hors de l'éditeur, dans un
  // shadow DOM : il n'hérite pas des couleurs du thème, posées sur .monaco-editor, et
  // s'affiche sans fond. Elles sont recopiées sur la page, d'où il les hérite.
  function themeVars() {
    const apply = () => {
      const node = document.querySelector('.monaco-editor');
      if (!node) return;
      const cs = getComputedStyle(node);
      for (let i = 0; i < cs.length; i++)
        if (cs[i].startsWith('--vscode-'))
          document.documentElement.style.setProperty(cs[i], cs.getPropertyValue(cs[i]));
    };
    apply();
    requestAnimationFrame(apply);   // feuille du thème mise à jour au rendu suivant
  }

  // monaco.languages.CompletionItemKind selon le genre envoyé par l'aperçu
  function kindOf(k) {
    const K = monaco.languages.CompletionItemKind;
    switch (k) {
      case 'tag': return K.Class;
      case 'property': return K.Property;
      case 'event': return K.Event;
      case 'attached': return K.Field;
      case 'value': return K.EnumMember;
      case 'directive': return K.Keyword;
      case 'handler': return K.Method;
      case 'markup': return K.Keyword;
      case 'resource': return K.Constant;
      default: return K.Text;
    }
  }

  function snippet(text, caretBack) {
    const esc = s => s.replace(/[\\$}]/g, '\\$&');
    if (!caretBack) return esc(text);
    const at = text.length - caretBack;
    return esc(text.substring(0, at)) + '$0' + esc(text.substring(at));
  }

  window.xk = {
    // texte venu de l'hôte (autre éditeur, inspecteur) : seule la partie changée est
    // remplacée, le curseur et l'historique d'annulation sont gardés. version, ack :
    // synchronisation versionnée (absents : appliqué sans contrôle) ; force : autre
    // fichier, appliqué quoi qu'il arrive
    setText(text, version, ack, force) {
      if (!model) return;
      if (!force && typeof ack === 'number' && ack < ver) return;   // frappe plus récente en route
      if (typeof version === 'number') base = version;
      // fins de ligne de la page (le tampon de l'IDE peut être en CRLF)
      text = text.replace(/\r\n/g, '\n');
      if (model.getEOL() !== '\n') text = text.replace(/\n/g, model.getEOL());
      const old = model.getValue();
      if (old === text) return;
      let start = 0;
      const max = Math.min(old.length, text.length);
      while (start < max && old.charCodeAt(start) === text.charCodeAt(start)) start++;
      let endOld = old.length, endNew = text.length;
      while (endOld > start && endNew > start && old.charCodeAt(endOld - 1) === text.charCodeAt(endNew - 1)) { endOld--; endNew--; }
      const a = model.getPositionAt(start), b = model.getPositionAt(endOld);
      applying = true;
      try {
        model.pushEditOperations([], [{ range: new monaco.Range(a.lineNumber, a.column, b.lineNumber, b.column),
          text: text.substring(start, endNew) }], () => null);
      } finally { applying = false; }
    },
    // élément sélectionné dans l'aperçu : sa balise sélectionnée et montrée
    reveal(l1, c1, l2, c2) {
      if (!editor) return;
      applying = true;
      try {
        const r = new monaco.Range(l1, c1, l2, c2);
        editor.setSelection(r);
        editor.revealRangeInCenterIfOutsideViewport(r);
      } finally { applying = false; }
    },
    // erreur de chargement du XAML, soulignée à sa ligne
    setErrors(list) {
      if (!model) return;
      monaco.editor.setModelMarkers(model, 'xaml', (list || []).map(e => ({
        severity: monaco.MarkerSeverity.Error, message: e.message,
        startLineNumber: e.line, startColumn: Math.max(1, e.col - 1),
        endLineNumber: e.line, endColumn: model.getLineMaxColumn(Math.min(e.line, model.getLineCount()))
      })));
    },
    // problèmes que le chargement ne signale pas (x:Name en double, champ du code-behind
    // sans élément) : soulignés à part, { line, col, endCol, error, message }
    setDiagnostics(list) {
      if (!model) return;
      monaco.editor.setModelMarkers(model, 'xaml-check', (list || []).map(e => ({
        severity: e.error ? monaco.MarkerSeverity.Error : monaco.MarkerSeverity.Warning, message: e.message,
        startLineNumber: e.line, startColumn: e.col, endLineNumber: e.line, endColumn: Math.max(e.endCol, e.col + 1)
      })));
    },
    setTheme(dark) { monaco.editor.setTheme(dark ? 'vs-dark' : 'vs'); themeVars(); },
    // commandes de l'hôte en tête du menu contextuel ([{ id, label }]) ; le choix est
    // renvoyé par { type: 'action', id }
    setActions(list) {
      if (!editor) return;
      actions.forEach(d => d.dispose());
      actions = (list || []).map((a, n) => editor.addAction({
        id: 'winui.' + a.id, label: a.label, contextMenuGroupId: 'navigation', contextMenuOrder: n,
        run: () => post({ type: 'action', id: a.id })
      }));
    },
    focus() { if (editor) editor.focus(); },
    // réponse de l'aperçu à une demande de complétion
    completion(id, prefix, items) {
      const p = pending.get(id);
      if (!p) return;
      pending.delete(id);
      const pos = p.position;
      const range = new monaco.Range(pos.lineNumber, Math.max(1, pos.column - prefix.length), pos.lineNumber, pos.column);
      p.resolve({
        suggestions: items.map((i, n) => ({
          label: i.t,
          kind: kindOf(i.k),
          detail: i.d,
          insertText: snippet(i.i, i.c),
          insertTextRules: monaco.languages.CompletionItemInsertTextRule.InsertAsSnippet,
          // ressources dans l'ordre de l'aperçu : fichier, projet, puis thèmes WinUI
          sortText: i.k === 'resource' ? '1' + String(n).padStart(5, '0') : (i.k === 'directive' ? '0' : '1') + i.t,
          range: range,
          // attribut ou extension inséré : la liste suivante suit (valeurs, gestionnaires, clés)
          command: (i.c || i.k === 'markup') ? { id: 'editor.action.triggerSuggest', title: '' } : undefined
        }))
      });
    }
  };

  require.config({ paths: { vs: 'vs' } });
  // langue de l'IDE (?lang=fr|de|ja) : menus et recherche de Monaco traduits. Le pack
  // (vs/nls/lang/*.js, même version) est un script ordinaire qui définit les messages :
  // chargé avant l'éditeur, qui les lit à son chargement
  const lang = (new URLSearchParams(location.search).get('lang') || '').toLowerCase();
  if (['fr', 'de', 'ja'].includes(lang)) {
    const pack = document.createElement('script');
    pack.src = 'vs/nls/lang/' + lang + '.js';
    pack.onload = pack.onerror = start;
    document.head.appendChild(pack);
  } else
    start();

  function start() {
  require(['vs/editor/editor.main'], function () {
    model = monaco.editor.createModel('', 'xml');
    model.updateOptions({ tabSize: 4, insertSpaces: true });
    editor = monaco.editor.create(document.getElementById('editor'), {
      model: model,
      automaticLayout: true,
      minimap: { enabled: false },
      fontFamily: 'Consolas, "Cascadia Mono", monospace',
      fontSize: 13,
      scrollBeyondLastLine: false,
      wordBasedSuggestions: 'off',
      quickSuggestions: false,
      suggestOnTriggerCharacters: true,
      renderLineHighlight: 'line',
      fixedOverflowWidgets: true
    });
    model.onDidChangeContent(() => {
      if (applying) return;
      ver++;
      post({ type: 'text', text: model.getValue(), ver: ver, base: base });
    });
    editor.onDidChangeCursorPosition(e => {
      if (applying) return;
      clearTimeout(caretTimer);
      caretTimer = setTimeout(() => post({ type: 'caret', line: e.position.lineNumber, col: e.position.column }), 150);
    });
    editor.addCommand(monaco.KeyMod.CtrlCmd | monaco.KeyCode.KeyS, () => post({ type: 'save' }));
    // F12 / Alt+F12 : raccourcis de l'IDE (code-behind, texte XAML), relayés à l'aperçu
    window.addEventListener('keydown', e => {
      if (e.key === 'F12') { e.preventDefault(); e.stopPropagation(); post({ type: 'key', alt: e.altKey }); }
    }, true);
    monaco.languages.registerCompletionItemProvider('xml', {
      triggerCharacters: ['<', ' ', '"', '.', '/', ':', '{'],
      provideCompletionItems(m, position) {
        const id = ++nextId;
        const offset = m.getOffsetAt(position);
        const all = m.getValue();
        return new Promise(resolve => {
          pending.set(id, { resolve, position });
          post({ type: 'complete', id, before: all.substring(0, offset), after: all.substring(offset, offset + 4000) });
          // sans réponse (aperçu occupé) : aucune proposition
          setTimeout(() => { if (pending.has(id)) { pending.delete(id); resolve({ suggestions: [] }); } }, 3000);
        });
      }
    });
    themeVars();
    post({ type: 'ready' });
  });
  }
})();
