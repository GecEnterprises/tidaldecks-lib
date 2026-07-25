'use strict';

const assert = require('node:assert/strict');
const test = require('node:test');
const {currentLine, fileBlocks, ghciInput} = require('../lib/evaluation');
const {ReplErrorParser} = require('../lib/errors');
const {BOOT, findProjectPath} = require('../lib/repl');

test('wraps multiline expressions for GHCi', () => {
  assert.equal(ghciInput('d1 $\n  volume 0.5'), ':\u007b\nd1 $\n  volume 0.5\n:}\n');
});

test('splits a livecoding file on blank lines', () => {
  assert.deepEqual(fileBlocks('d1 $ volume 0.5\n\nd2 $ volume 0.7\n'), [
    'd1 $ volume 0.5',
    'd2 $ volume 0.7',
  ]);
});

test('finds a TidalDecks Cabal project', () => {
  assert.equal(findProjectPath('', [process.cwd(), '../..']), '../..');
});

test('boots live deck and mixer send bindings', () => {
  assert.match(BOOT, /let d1 plan = sendDeckRequest/);
  assert.match(BOOT, /let mixer plan = sendMixerRequest/);
});

test('returns the current line and its flash range', () => {
  const editor = {
    getSelectedText: () => '',
    getCursorBufferPosition: () => ({row: 2}),
    lineTextForBufferRow: () => 'd1 $ volume 0.5',
  };
  assert.deepEqual(currentLine(editor), {
    source: 'd1 $ volume 0.5',
    range: [[2, 0], [2, 15]],
  });
});

test('extracts invalid request errors across REPL output chunks', () => {
  const parser = new ReplErrorParser();
  assert.deepEqual(parser.push('*** Exception: user error (TidalDecks: inv'), []);
  assert.deepEqual(
    parser.push('alid request: Load Code must contain six characters)\n'),
    ['Load Code must contain six characters'],
  );
});
