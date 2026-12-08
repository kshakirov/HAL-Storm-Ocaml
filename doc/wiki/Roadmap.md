# Roadmap

[Русский](Roadmap-RU) · [Home](Home) · [Русская главная](Home-RU)

## Milestone transition

- [#2: Parser Infrastructure & Structural Tape Prototype](https://github.com/kshakirov/HAL-Storm-Ocaml/milestone/2) — completed prototype checkpoint with documented intentional debt, not parser certification.
- [#3: Structural Tape Engine & Dynamic Binary RPC](https://github.com/kshakirov/HAL-Storm-Ocaml/milestone/3) — the new open stage.
- Historical milestone #1 keeps its original name and closes as an earlier prototype stage. Unfinished issue #4 stays open as debt.

## Track A — Structural Computation

Tape navigation, structural search, paths/JSONPath, matching, Mini-Refal and structural Markov transformations. First complete experiment: [#11: a.b.c](https://github.com/kshakirov/HAL-Storm-Ocaml/issues/11), a child scope of #9. Use supported input or an explicit Tape fixture; search keys only at the current level and skip unrelated nesting via link. Agree the minimal API before code. Do not prebuild a global key index.

## Track B — Dynamic Binary Format

Investigate Tape as a standalone dynamic representation and foundation for a schema-free format, serialization/deserialization and internal Tape versus wire representation. Encoding, layout, references, framing and versioning are not selected. Implementation requires a separate architectural decision and experimental criteria.

## Track C — RPC

Static RPC with Protobuf (#8), dynamic RPC on the future representation, routing/dispatch and transport integration. API, framing, errors, backpressure and ownership require separate decisions. Resume #8 debt only when the chosen RPC experiment needs it.

## Working rule

Tracks define a direction, not an approved technical design. [Debt](Technical-Debt) does not block the stage unless it blocks the specific experiment. Do not demand complete parsers before useful Tape work. The independent research program runs alongside engineering.
