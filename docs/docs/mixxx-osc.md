---
sidebar_position: 4
title: Mixxx OSC baseline
---

# Mixxx OSC baseline

TidalDecks uses the generic Mixxx operations for individual controls and an
adapter operation for atomic deck plans.

## Apply a deck plan

```text
/mixxx/tidal-decks/v1/deck/apply
    int deck
    string loadCode
    float volume
    int transport
    int hotcue
```

Transport is `1` for play, `0` for pause at the current position, and `-1` for
stop and return to the beginning. Mixxx waits for the requested track to finish
loading before applying the remaining operations.

The request is a patch: every field after `deck` is optional. Because OSC uses
a fixed type signature, omitted values are encoded with sentinels: an empty Load
Code, volume `-1`, transport `2`, and hotcue `0`. At least one operation must be
present. This allows expressions such as `d1 $ jumpcue 2` or
`d1 $ play $ volume 0.5` without reloading the current track.

## Set state

```text
/mixxx/v1/control/set string group string key float value
```

Use `set` for persistent state such as `play`, volume, rate, and crossfader
position.

## Trigger an action

```text
/mixxx/v1/control/trigger string group string key
```

Trigger sends a `1.0` then `0.0` pulse. It is for momentary actions such as beat
jumps and hotcue activation. Triggering `play` starts and immediately stops the
deck, so use `set` for transport state.

Reads, responses, subscriptions, and feedback are deferred until they can be
designed alongside the TidalDecks stream implementation.
