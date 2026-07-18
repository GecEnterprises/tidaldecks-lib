---
sidebar_position: 2
title: Patterns
---

# Patterns

A `Pattern a` is a function from a queried time arc to events. Time is measured
in rational cycles, avoiding cumulative floating-point clock drift in the pure
pattern layer.

```haskell
let phrase = steps [Just "play", Nothing, Just "cue", Nothing]
queryArc phrase (Arc 0 1)
```

The initial combinators are deliberately compact:

- `atom` repeats one value each cycle;
- `steps` divides every cycle into equally sized steps;
- `silence` produces no events;
- `stack` layers patterns;
- `fast` and `slow` transform pattern time.

Patterns are pure and independently testable. They do not perform network I/O
or assume Mixxx is present. The upcoming stream layer will turn event onsets
into timestamped OSC messages while keeping scheduling away from Mixxx's audio
thread.
