'use strict';

function currentLine(editor) {
  const selection = editor.getSelectedText();
  if (selection.trim()) {
    return {source: selection, range: editor.getSelectedBufferRange()};
  }
  const row = editor.getCursorBufferPosition().row;
  const source = editor.lineTextForBufferRow(row);
  return {source, range: [[row, 0], [row, source.length]]};
}

function currentBlock(editor) {
  const selection = editor.getSelectedText();
  if (selection.trim()) {
    return {source: selection, range: editor.getSelectedBufferRange()};
  }

  const lines = editor.getText().split(/\r?\n/);
  const cursorRow = editor.getCursorBufferPosition().row;
  let start = cursorRow;
  let stop = cursorRow;
  while (start > 0 && lines[start - 1].trim()) start -= 1;
  while (stop + 1 < lines.length && lines[stop + 1].trim()) stop += 1;
  const source = lines.slice(start, stop + 1).join('\n');
  return {
    source,
    range: [[start, 0], [stop, lines[stop].length]],
  };
}

function fileBlocks(text) {
  return text
    .split(/(?:\r?\n){2,}/)
    .map((block) => block.trim())
    .filter(Boolean);
}

function ghciInput(source) {
  const trimmed = source.trim();
  if (!trimmed) return '';
  if (!trimmed.includes('\n')) return `${trimmed}\n`;
  return `:{\n${trimmed}\n:}\n`;
}

module.exports = {currentLine, currentBlock, fileBlocks, ghciInput};
