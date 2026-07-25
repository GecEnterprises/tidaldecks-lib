'use strict';

const fs = require('fs');
const path = require('path');
const {spawn} = require('child_process');
const {ghciInput} = require('./evaluation');

const BOOT = [
  ':set -XOverloadedStrings',
  ':set -Wno-name-shadowing',
  ':set prompt "tidaldecks> "',
  ':set prompt-cont "tidaldecks| "',
  'import Sound.TidalDecks hiding (d1, d2, mixer)',
  'import qualified Sound.TidalDecks as TD',
  'let d1 plan = sendDeckRequest defaultEndpoint (TD.d1 plan)',
  'let d2 plan = sendDeckRequest defaultEndpoint (TD.d2 plan)',
  'let mixer plan = sendMixerRequest defaultEndpoint (TD.mixer plan)',
].join('\n') + '\n';

class TidalDecksRepl {
  constructor({command, cwd, onOutput, onExit}) {
    this.command = command;
    this.cwd = cwd;
    this.onOutput = onOutput;
    this.onExit = onExit;
    this.process = null;
  }

  start() {
    if (this.process) return;
    this.onOutput(`Starting ${this.command} repl tidal-decks in ${this.cwd}\n`);
    this.process = spawn(
      this.command,
      ['repl', 'tidal-decks', '--repl-options=-ignore-dot-ghci'],
      {cwd: this.cwd, stdio: ['pipe', 'pipe', 'pipe']},
    );
    this.process.stdout.on('data', (chunk) => this.onOutput(chunk.toString()));
    this.process.stderr.on('data', (chunk) => this.onOutput(chunk.toString()));
    this.process.on('error', (error) => this.onOutput(`REPL error: ${error.message}\n`));
    this.process.on('exit', (code, signal) => {
      this.onOutput(`REPL stopped (${signal || code}).\n`);
      this.process = null;
      this.onExit(code, signal);
    });
    this.process.stdin.write(BOOT);
  }

  evaluate(source) {
    this.start();
    const input = ghciInput(source);
    if (input) this.process.stdin.write(input);
  }

  stop() {
    if (!this.process) return;
    this.process.kill();
    this.process = null;
  }
}

function findProjectPath(configuredPath, projectPaths) {
  const candidates = [configuredPath, ...projectPaths].filter(Boolean);
  return candidates.find((candidate) => fs.existsSync(path.join(candidate, 'tidal-decks.cabal')));
}

module.exports = {BOOT, TidalDecksRepl, findProjectPath};
