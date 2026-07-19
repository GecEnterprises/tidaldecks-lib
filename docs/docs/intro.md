---
sidebar_position: 1
title: Get started
---

# Get started

TidalDecks is a small TidalCycles-inspired Haskell environment for live-coding
DJ operations. Mixxx is the first target. Generic controls use Mixxx's generic
OSC controller, while atomic Load Code deck plans use the separate TidalDecks
adapter layer.

## Build the client

Install GHC and Cabal, then run:

```shell
cabal update
cabal build all
cabal test all
```

Enable OSC in the TidalDecks Mixxx adapter at `127.0.0.1:7000`, then use a Load
Code shown in Mixxx's library:

```shell
cabal run tidal-decks -- 1 funstu play 2 0.5
```

## Live-code in GHCi

```shell
cabal repl
```

```haskell
import Sound.TidalDecks

sendDeckRequest defaultEndpoint $
  d1 $ setsong "funstu" $ play $ jumpcue 2 # volume 0.5

sendDeckRequest defaultEndpoint $
  d1 $ setsong "funstu" $ pause $ jumpcue 2 # volume 0.5

sendDeckRequest defaultEndpoint $
  d1 $ setsong "funstu" $ stop $ jumpcue 2 # volume 0.5
```

Transport-only patches leave the loaded song and other deck state unchanged:

```haskell
sendDeckRequest defaultEndpoint $ d1 $ play
sendDeckRequest defaultEndpoint $ d1 $ pause
sendDeckRequest defaultEndpoint $ d1 $ stop
```

Loop requests may also be sent alone or composed with other deck state:

```haskell
sendDeckRequest defaultEndpoint $ d1 $ loopbeats 4
sendDeckRequest defaultEndpoint $ d1 $ loop off
sendDeckRequest defaultEndpoint $ d1 $ loopin # loopout
sendDeckRequest defaultEndpoint $ d1 $ loopexit
sendDeckRequest defaultEndpoint $ d1 $ looprecall
sendDeckRequest defaultEndpoint $ d1 $ loophalve
sendDeckRequest defaultEndpoint $ d1 $ loopdouble
sendDeckRequest defaultEndpoint $ d1 $ reloop
```

`loopbeats` and `loop on`/`off` are desired state and do not toggle when
repeated. Manual loop operations are actions and retain composition order.
`loopexit` and `looprecall` are one-direction actions; `reloop` is the explicit
toggle form.

Beat jumps use a positive or negative beat count:

```haskell
sendDeckRequest defaultEndpoint $ d1 $ beatjump 4
sendDeckRequest defaultEndpoint $ d1 $ beatjump (-8)
```

Inside an active loop, the same operation moves the loop by that many beats.

Invalid plans raise a client error before OSC is sent. Pulsar displays the
validation message both as a notification and in the TidalDecks console.

In Pulsar, the live `d1` and `d2` bindings send automatically, so the
`sendDeckRequest` wrapper is omitted.
