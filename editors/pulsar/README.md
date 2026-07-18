# TidalDecks for Pulsar

This package adds `.tidaldecks` syntax highlighting, DSL completions, and a
persistent Cabal REPL to Pulsar.

## Develop locally

From the TidalDecks monorepo:

```shell
npm test
pulsar -p link ./editors/pulsar
```

Open the monorepo as a Pulsar project, create a `.tidaldecks` file, then use:

- `Shift+Enter` or `Ctrl+Enter` (`Cmd+Enter` on macOS): selection or current line
- `Ctrl+Alt+Enter` (`Cmd+Alt+Enter` on macOS): selection or current blank-line block
- `Ctrl+Alt+Shift+Enter`: every blank-line-separated block in the file

The REPL automatically imports `Sound.TidalDecks` and binds live `d1` and `d2`
functions that send to the default Mixxx endpoint.
The evaluated selection or line flashes briefly when it is sent to the REPL.
