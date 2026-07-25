---
sidebar_position: 4
title: Mixxx OSC baseline
---

# Mixxx OSC baseline

TidalDecks uses generic Mixxx operations for individual controls and a separate
adapter request for atomic deck plans.

## Apply an atomic deck plan

```text
/mixxx/tidal-decks/v2/deck/apply
    int requestId
    int deck
    repeated (string operation, typed value)
```

Desired operations are right-biased by ownership key before encoding. Ordered
actions retain source order. Mixxx validates the complete operation list before
applying it and waits for a requested track load before applying the remaining
operations.

The `crossfade.assignment` desired operation carries Mixxx's native
crossfader-bus values: `0` for left, `1` for center/bypass, and `2` for right.

This V2 adapter protocol is downstream TidalDecks support. It is not part of the
generic upstream Mixxx OSC surface.

## Set native control state

```text
/mixxx/v1/control/set string group string key float value
```

Use `set` for native persistent values such as play state, volume, rate, and
crossfader position.

`MixerPlan` sends `[Master], crossfader` through this generic operation. Its
validated range is `-1 .. 1`; it does not add a TidalDecks-specific mixer
message to the adapter protocol.

## Set a normalized parameter

```text
/mixxx/v1/control/set-parameter string group string key float parameter
```

The parameter is finite and between `0` and `1`. This corresponds to Mixxx
`ControlProxy::setParameter` and allows controls such as EQ bands to retain
useful semantics across implementations with different native ranges.

## Trigger an action

```text
/mixxx/v1/control/trigger string group string key
```

Trigger sends a `1.0` then `0.0` pulse. It is for momentary actions. Triggering
`play` starts and immediately stops the deck, so use `set` for transport state.

Reads, responses, subscriptions, and feedback remain deferred to the runtime
state phase.
