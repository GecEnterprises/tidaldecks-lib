# TidalDecks documentation

This Docusaurus site contains the user and architecture documentation for
TidalDecks.

```shell
npm install
npm start
```

Validate a production build with:

```shell
npm run typecheck
npm run build
```

Design work that is not yet a user-facing or implemented API lives in
[`internal/`](internal/README.md). Keep speculative semantics there until the
runtime and protocol support have been validated.
