# HAL-Storm — OCaml

[Русский](README.ru.md) · [Wiki](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki) · [Roadmap](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Roadmap)

HAL-Storm is a universal computational and communication engine being developed in OCaml. Its primary engineering priority is high-performance binary RPC. HTTP, Protobuf, dynamic RPC, structural computation and composable automata are complementary directions. JSON is one input format, not the architectural center.

This is project positioning, not a claim that these capabilities are all implemented. Internal Structural Tape and a future schema-free dynamic wire format are separate design questions; Tape is a candidate foundation for a functional alternative to schema-first Protobuf, not an already defined wire protocol.

## Current checkpoint

Parser Infrastructure & Structural Tape Prototype is closed with intentional technical debt. Existing code demonstrates an Eio/HTTP path, Protobuf field callbacks, positional Markov rewriting/restoration, and linked JSON Structural Tape with selected tests. It does not provide complete protocol implementations or proven zero-allocation execution.

## Next stage

[Structural Tape Engine & Dynamic Binary RPC](https://github.com/kshakirov/HAL-Storm-Ocaml/milestone/3):

- Track A: Tape navigation, structural search/matching, JSONPath-like access, Mini-Refal and structural transformations.
- Track B: investigate a dynamic binary format without a predefined schema; define internal representation versus wire separately.
- Track C: static Protobuf RPC and dynamic RPC, dispatch/routing and transport integration.

First experiment: [#11 — a.b.c navigation over Tape](https://github.com/kshakirov/HAL-Storm-Ocaml/issues/11). Deferred parser work is resumed only if a specific experiment needs it.

## Evidence and documentation

- [Current architecture](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Architecture)
- [Technical Debt Register](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Technical-Debt)
- [Transition audit](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Milestone-Transition)
- [Engineering Decisions](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Engineering-Decisions)
- [Independent Research](https://github.com/kshakirov/HAL-Storm-Ocaml/wiki/Research)
- [Wiki sources](doc/wiki/README.md)

With the configured OCaml 5 / opam environment: `dune build @all` and `dune runtest`. These passed on 2026-12-08; clean-host package reproducibility remains debt. The optional HTTP experiment is `dune exec ./bin/main.exe` on TCP 8081.

Historical ADRs are preserved. [Earlier README](doc/history/README-before-transition-2026-12-08.md) is archived rather than used as current performance evidence.
