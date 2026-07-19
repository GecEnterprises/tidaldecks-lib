# Atomic primitive implementation phases

Status: implementation plan; each phase ends with manual Mixxx validation.

These phases extend the small working deck API before setlists, track triggers,
or automations are implemented. Every primitive must work alone, compose with
the existing primitives, leave unspecified state unchanged, and avoid toggling
when its requested state is already effective.

## Phase 1: typed plan foundation

Replace the growing collection of optional fields with two explicit operation
classes:

- desired state, keyed by ownership and composed last-value-wins;
- immediate actions, retained in source order.

The OSC representation must be able to carry a variable number of validated
operations. The downstream Mixxx adapter validates the complete request before
applying it. The generic Mixxx OSC surface remains unaware of TidalDecks plans.

Existing `setsong`, transport, `jumpcue`, and `volume` behavior must remain
compatible.

Automated validation:

- composition and right-bias tests;
- immediate-action ordering tests;
- encoder/decoder rejection tests for malformed or unsupported operations;
- existing Haskell and Pulsar test suites.

Manual validation:

- repeat existing load, play, pause, stop, cue, and volume examples;
- confirm repeated desired state is a no-op;
- confirm OSC logs show one accepted plan and no duplicate load.

## Phase 2: looping

Proposed deck primitives:

```haskell
d1 $ loopbeats 4
d1 $ loop on
d1 $ loop off
d1 $ loopin
d1 $ loopout
d1 $ reloop
d1 $ loophalve
d1 $ loopdouble
```

`loopbeats n` means ensure an `n`-beat loop is active. It must not toggle a
matching active loop off. `loop on` activates an existing valid loop without
jumping; `loop off` exits it. The remaining forms are ordered actions.

Relevant Mixxx controls include `beatloop_size`, `beatloop_activate`,
`loop_enabled`, `loop_in`, `loop_out`, `reloop_toggle`, `loop_halve`, and
`loop_double`.

Manual validation:

- create and exit 1-, 4-, and 8-beat loops while playing;
- send the same `loopbeats` expression twice and confirm it stays active;
- pause inside a loop and confirm loop state is preserved;
- test `loopin`/`loopout`, halve, double, and reloop from the UI waveform.

## Phase 3: tempo and sync

Proposed deck primitives:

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

`bpm` is desired effective playback BPM. `speed` is a playback ratio where
`1.0` is the analyzed track speed; it must not expose Mixxx's pitch-range-
dependent raw `rate` slider. Persistent sync state and one-shot sync actions
remain separate.

Relevant Mixxx controls include `bpm`, `file_bpm`, `rate_ratio`,
`sync_enabled`, `sync_leader`, `beatsync`, `beatsync_phase`, and
`beatsync_tempo`.

Manual validation:

- set BPM on an unsynced deck and inspect the pitch/BPM display;
- apply the same BPM twice and confirm there is no movement on the second send;
- test `speed` with two different configured pitch ranges;
- make two decks deliberately disagree, then validate tempo-only, phase-only,
  one-shot beat sync, persistent follower sync, and leader selection;
- confirm loading another track does not accidentally retain an impossible BPM
  operation from an old load generation.

## Phase 4: channel EQ

Proposed deck primitives:

```haskell
d1 $ low 0.5 # mid 0.5 # high 0.5
d1 $ lowkill on
d1 $ midkill off
d1 $ highkill on
```

Values are normalized parameters and must use Mixxx parameter semantics, not a
blind native `setValue`. Mixxx's deck aliases are `filterLow`, `filterMid`,
`filterHigh`, and their corresponding `*Kill` controls. Reserve `lowcut` and
`highcut` for actual frequency-cut filters rather than EQ-band gain.

This phase should add a generic normalized-parameter operation to the upstream
OSC proposal, equivalent to Mixxx `setParameter`, while keeping the friendly EQ
names in TidalDecks.

Manual validation:

- move every EQ knob through minimum, neutral, and maximum;
- validate each kill independently and in composition;
- change the configured Mixxx equalizer implementation and confirm normalized
  TidalDecks values retain useful semantics;
- confirm a manual UI move remains untouched until a new expression is sent.

## Phase 5: mixer and crossfader

Introduce a mixer target rather than pretending the crossfader belongs to one
deck:

```haskell
mixer $ crossfader (-1)
mixer $ crossfader 0
mixer $ crossfader 1

d1 $ crossfade left
d2 $ crossfade right
```

The Mixxx controls are `[Master], crossfader`, with range `-1 .. 1`, and each
deck's `orientation`. A `MixerPlan` composes by the same desired-state rules as
a `DeckPlan`.

Manual validation:

- assign decks left, right, and center/bypass;
- move the crossfader to both edges and center;
- verify that repeated positions are no-ops;
- verify deck volume and crossfader expressions do not overwrite one another.

## Phase 6: effect-unit routing and shared state

Keep deck-to-unit routing distinct from editing a shared effect unit:

```haskell
d1 $ fxsend 1 on # fxsend 2 off
fx1 $ enabled on # wet 0.4 # super 0.7
fx2 $ enabled off
```

Deck routing maps to controls such as
`[EffectRack1_EffectUnit1], group_[Channel1]_enable`. Shared unit state uses
`enabled`, `mix`, and `super1`. Individual slot selection and effect-specific
parameters are deferred because their meaning depends on the loaded effect.

Manual validation:

- route one deck to FX1 and another to FX2;
- confirm changing FX1 affects every source routed to FX1 but not FX2;
- validate unit enable, dry/wet, and super-knob endpoints;
- turn a route off without disabling or resetting the shared unit;
- repeat every desired state and confirm no toggles occur.

## Exit review

After Phase 6, review the complete primitive vocabulary before building
automations and setlists. In particular, decide whether additional atomic
families such as beat jump, key lock/key shift, headphone cue, pregain, sampler
control, or effect-slot selection are necessary for the first public runtime.
Update the conflict matrix for every accepted primitive before scheduling can
own it.
