'use strict';

class ConsoleView {
  constructor() {
    this.element = document.createElement('section');
    this.element.classList.add('tidaldecks-console', 'native-key-bindings');
    this.element.tabIndex = -1;
    this.output = document.createElement('pre');
    this.element.appendChild(this.output);
  }

  getTitle() { return 'TidalDecks REPL'; }
  getURI() { return 'tidaldecks://repl'; }
  getDefaultLocation() { return 'bottom'; }
  getElement() { return this.element; }
  append(text) {
    this.output.textContent += text;
    this.element.scrollTop = this.element.scrollHeight;
  }
}

module.exports = ConsoleView;
