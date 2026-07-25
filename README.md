# TidalDecks

TidalDecks is a TidalCycles-inspired live-coding environment for DJ operations.
Its first backend controls Mixxx through Mixxx's generic OSC controller API.

This repository is intentionally separate from Mixxx. Mixxx owns the generic
OSC transport; TidalDecks owns musical patterns, client-side errors, and the
live-coding experience.

## Monorepo layout

```text
src/, app/, test/       Haskell library, CLI, and tests
docs/                   Docusaurus documentation
editors/shared/         Editor-neutral DSL completion metadata
editors/pulsar/         Pulsar live-coding package
examples/               `.tidaldecks` live sets
```

The Haskell package stays at the repository root, so existing Cabal commands
continue to work. JavaScript editor packages are managed as npm workspaces.

## Development

```shell
cabal update
cabal build all
cabal test all
cabal repl
npm test
```

The first deck-plan expression is:

```haskell
d1 $ setsong "funstu" $ play $ jumpcue 2 # volume 0.5
```

It describes one atomic request: resolve `funstu` from Mixxx's in-memory Load
Code index, load it into deck 1, jump to hotcue 2 if it exists, set volume to
50%, and play. Send it with:

```haskell
sendDeckRequest defaultEndpoint $
    d1 $ setsong "funstu" $ play $ jumpcue 2 # volume 0.5
```

Use `pause` instead of `play` to pause at the current position, or `stop` to
stop and return to the beginning:

```haskell
d1 $ setsong "funstu" $ pause $ jumpcue 2 # volume 0.5
d1 $ setsong "funstu" $ stop $ jumpcue 2 # volume 0.5
```

Transport commands also work as complete partial plans and do not require a
song change:

```haskell
d1 $ play
d1 $ pause
d1 $ stop
```

Loop state is idempotent, while manual loop controls remain ordered actions:

```haskell
d1 $ loopbeats 4
d1 $ loop off
d1 $ loopin # loopout
d1 $ loopexit
d1 $ looprecall
d1 $ loophalve
d1 $ loopdouble
d1 $ reloop
```

Sending `loopbeats 4` again while the four-beat loop is active leaves it
active. It does not behave like Mixxx's loop toggle.
`loopexit` exits only, while `looprecall` jumps back to and activates the saved
loop only when it is inactive. `reloop` exposes Mixxx's toggle behavior.

Beat jumps are signed ordered actions:

```haskell
d1 $ beatjump 4
d1 $ beatjump (-8)
d1 $ beatjumpabs 32
d1 $ beatjumpabs 64
```

When the playhead is inside an active loop, Mixxx moves the loop by the
requested beat count instead of moving only the playhead.
`beatjumpabs` always targets the numbered analyzed beat, where beat 1 is the
first beat in the track.

Tempo and persistent sync are desired state; one-shot sync operations remain
ordered actions:

```haskell
d1 $ bpm 128
d1 $ speed 1.05
d1 $ sync on
d1 $ sync off
d1 $ sync leader
d1 $ beatsync
d1 $ phasesync
d1 $ temposync
```

`bpm` and `speed` own the same tempo field, so the rightmost one wins when they
are composed. `speed 1` is the track's analyzed speed and does not depend on
Mixxx's configured pitch-slider range.

EQ values are normalized across Mixxx equalizer implementations:

```haskell
d1 $ low 0.2 # mid 0.5 # high 0.8
d1 $ lowkill on
d1 $ midkill off
d1 $ highkill on
```

The band values use Mixxx parameter semantics rather than raw control values.
`low`, `mid`, and `high` mean EQ gain; `lowcut` and `highcut` remain reserved
for future cutoff-frequency filters.

Decks can be assigned to a crossfader bus, independently of the global mixer
position:

```haskell
d1 $ crossfade left
d2 $ crossfade right
mixer $ crossfader 0
```

The assignment values are `left`, `center`, and `right`. Crossfader positions
range from `-1` at the left edge through `0` at center to `1` at the right
edge. Repeated assignments and positions are desired state, not toggles.

Or from the command line, with OSC enabled on `127.0.0.1:7000`:

```shell
cabal run tidal-decks -- 1 funstu play 2 0.5
cabal run tidal-decks -- 1 funstu pause 2 0.5
cabal run tidal-decks -- 1 funstu stop 2 0.5
```

These atomic requests require the TidalDecks Mixxx adapter branch. Invalid
plans are rejected by the client before a network packet is sent. The Pulsar
package shows the validation problem as an error notification and in its REPL
console.

The initial pattern API can be explored from `cabal repl`:

```haskell
import Sound.TidalDecks
queryArc (steps [Just "play", Nothing, Just "cue", Nothing]) (Arc 0 1)
```

The documentation site lives in `docs/` and uses Docusaurus.

## Pulsar

Link the development package into Pulsar:

```shell
pulsar -p link ./editors/pulsar
```

Open this repository in Pulsar and edit a `.tidaldecks` file. `Shift+Enter` or
`Ctrl+Enter` evaluates the selection or current line. `Ctrl+Alt+Enter` evaluates
the current blank-line-separated block. Evaluated code flashes briefly when it
is sent. See `editors/pulsar/README.md` for all commands.
