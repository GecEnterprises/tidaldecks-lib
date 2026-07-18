---
sidebar_position: 3
title: Architecture
---

# Architecture

```text
Haskell expression
    -> pure Pattern ControlMessage
    -> TidalDecks stream and clock
    -> OSC messages and immediate bundles
    -> generic Mixxx OSC controller
    -> ControlProxy
    -> Mixxx ControlObject
```

The boundary is intentional:

- TidalDecks owns parsing, pattern transformations, client errors, and musical
  scheduling.
- Mixxx owns generic OSC transport, validation, and safe control dispatch.
- Mixxx's real-time audio thread never parses OSC or performs network I/O.

OSC timetags do not promise sample accuracy. A future musical scheduler needs a
separate design informed by measured latency and actual performance patterns.
