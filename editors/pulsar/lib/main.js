'use strict';

const {CompositeDisposable} = require('atom');
const api = require('../../shared/api.json');
const ConsoleView = require('./console-view');
const {ReplErrorParser} = require('./errors');
const {currentBlock, currentLine, fileBlocks} = require('./evaluation');
const {TidalDecksRepl, findProject} = require('./repl');

module.exports = {
  config: require('../package.json').configSchema,

  activate() {
    this.disposables = new CompositeDisposable();
    this.console = new ConsoleView();
    this.repl = null;
    this.replErrorParser = new ReplErrorParser();
    this.disposables.add(atom.workspace.addOpener((uri) =>
      uri === 'tidaldecks://repl' ? this.console : undefined));
    this.disposables.add(atom.commands.add('atom-workspace', {
      'tidaldecks:evaluate': () => this.withEditor((editor) =>
        this.evaluateEditorRange(editor, currentLine(editor))),
      'tidaldecks:evaluate-block': () => this.withEditor((editor) =>
        this.evaluateEditorRange(editor, currentBlock(editor))),
      'tidaldecks:evaluate-file': () => this.withEditor((editor) =>
        this.evaluateFile(editor)),
      'tidaldecks:restart-repl': () => this.restartRepl(),
      'tidaldecks:toggle-console': () => atom.workspace.toggle('tidaldecks://repl'),
    }));
  },

  deactivate() {
    if (this.repl) this.repl.stop();
    if (this.disposables) this.disposables.dispose();
  },

  withEditor(callback) {
    const editor = atom.workspace.getActiveTextEditor();
    if (editor) callback(editor);
  },

  ensureRepl() {
    if (this.repl) return this.repl;
    const project = findProject(
      atom.config.get('tidaldecks.projectPath'),
      atom.project.getPaths(),
    );
    if (!project) {
      atom.notifications.addError('TidalDecks project not found', {
        detail: 'Open a generated TidalDecks session or configure the directory ' +
          'containing tidaldecks-session.cabal or tidal-decks.cabal.',
      });
      return null;
    }
    this.repl = new TidalDecksRepl({
      command: atom.config.get('tidaldecks.cabalPath') || 'cabal',
      cwd: project.cwd,
      target: project.target,
      onOutput: (text) => this.handleReplOutput(text),
      onExit: () => { this.repl = null; },
    });
    return this.repl;
  },

  evaluate(source) {
    const repl = this.ensureRepl();
    if (!repl || !source.trim()) return false;
    atom.workspace.open('tidaldecks://repl', {activatePane: false, searchAllPanes: true});
    repl.evaluate(source);
    return true;
  },

  evaluateEditorRange(editor, evaluation) {
    if (this.evaluate(evaluation.source)) {
      this.flashRange(editor, evaluation.range);
    }
  },

  handleReplOutput(text) {
    this.console.append(text);
    this.replErrorParser.push(text).forEach((detail) => {
      atom.notifications.addError('TidalDecks command rejected', {
        detail,
        dismissable: true,
      });
    });
  },

  evaluateFile(editor) {
    const blocks = fileBlocks(editor.getText());
    if (!blocks.length) return;
    let sent = false;
    blocks.forEach((block) => { sent = this.evaluate(block) || sent; });
    if (sent) {
      this.flashRange(editor, editor.getBuffer().getRange());
    }
  },

  flashRange(editor, range) {
    const marker = editor.markBufferRange(range, {invalidate: 'touch'});
    editor.decorateMarker(marker, {
      type: 'highlight',
      class: 'tidaldecks-evaluated',
    });
    setTimeout(() => marker.destroy(), 180);
  },

  restartRepl() {
    if (this.repl) this.repl.stop();
    this.repl = null;
    this.ensureRepl()?.start();
  },

  provideAutocomplete() {
    return {
      selector: '.source.tidal-decks',
      disableForSelector: '.source.tidal-decks .comment',
      inclusionPriority: 2,
      suggestionPriority: 2,
      getSuggestions({prefix}) {
        return api
          .filter((entry) => entry.text.startsWith(prefix))
          .map((entry) => ({
            displayText: entry.text,
            snippet: entry.snippet,
            type: entry.type,
            leftLabel: entry.signature,
            description: entry.description,
          }));
      },
    };
  },
};
