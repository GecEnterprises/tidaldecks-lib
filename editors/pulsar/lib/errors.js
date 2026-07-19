'use strict';

const INVALID_REQUEST_PREFIX = 'TidalDecks: invalid request:';

class ReplErrorParser {
  constructor() {
    this.buffer = '';
  }

  push(text) {
    const lines = (this.buffer + text).split(/\r?\n/);
    this.buffer = lines.pop().slice(-4096);
    return lines.flatMap((line) => {
      const marker = line.indexOf(INVALID_REQUEST_PREFIX);
      if (marker < 0) return [];
      let detail = line.slice(marker + INVALID_REQUEST_PREFIX.length).trim();
      if (detail.endsWith(')')) detail = detail.slice(0, -1);
      return [detail || 'The deck plan is invalid.'];
    });
  }
}

module.exports = {INVALID_REQUEST_PREFIX, ReplErrorParser};
