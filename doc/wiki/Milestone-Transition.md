# Milestone transition audit — 2026-12-08

[Русский](Milestone-Transition-RU) · [Home](Home) · [Русская главная](Home-RU)

## Basis and boundary

Request: HAL-Storm — Milestone Transition, 2026-12-08. Source/test baseline: `e6ecde2`. No .ml, Dune or historical ADR changes. This is an organizational transition, not production readiness.

## Verification

- `dune build @all`: passed.
- `dune runtest --force`: passed; four configured executables in test/dune.
- HTTP: one fixture compares state/index/offsets for whole versus bytewise input.
- Protobuf: varint callback, hello payload, split length varint followed by 130 bytes, fixed32 1.5. Varint150 itself is not asserted as a decoded value.
- Markov: terminal quote position72, forward/reverse markers, literal AA/BB preservation.
- Tape: exact selected structures, object/array string values, whitespace after array strings, same-buffer pause/append/resume with split backslash and restoration without duplicates.
- Read doc/automaton_1.smv. Did not run nuXmv, benchmarks, a live HTTP socket test or arbitrary partition exploration in this audit.

## GitHub disposition

| Object | Outcome |
|---|---|
| Historical milestone #1, «Гребёнка» | Closed as a prototype stage; original title retained, limitations recorded |
| Milestone #2, Parser Infrastructure & Structural Tape Prototype | Closed after documentation as an umbrella checkpoint with intentional debt |
| Milestone #3, Structural Tape Engine & Dynamic Binary RPC | Open with tracks A/B/C |
| #4 | Open PBT debt, removed from old milestone |
| #6 | Open Markov debt/research with updated implementation evidence |
| #8 | Open Protobuf debt/research, assigned to new milestone as Track C groundwork |
| #10 | Open array debt/follow-up; tested examples recorded without declaring general completeness |
| #9 | Active epic in the new milestone, perspective expanded without choosing a wire design |
| #11 | New narrow a.b.c child experiment, not a duplicate epic |
| #1/#2/#3/#5/#7 | Historical closed issues not reopened or renamed |

## Findings

[TD-01–TD-10](Technical-Debt) records state, limitations, links, impact and return triggers. HTTP/Protobuf remain prototypes, the formal model differs from code, and JSON completeness/general continuation/allocation claims are unproven. Passing local tests is not protocol readiness.

## Documentation

Updated README EN, README.ru.md, bilingual Wiki Home/Architecture/Roadmap/Research/Technical-Debt/Milestone-Transition and navigation, plus Tape/transport descriptions. Prior README archived in doc/history. ADR-0001 and ADR-0002 and imported context snapshots remain unchanged. This audit is a new transition record, not an overwrite of doc/snapshots/current.md.

## Separate architectural decisions

Wire format, internal Tape versus serialization, typing/evolution, serialized ownership, RPC framing/routing/errors/backpressure require separate ADRs. Agree a navigation API before implementation. None of these designs is accepted here.

## First experiment

[#11](https://github.com/kshakirov/HAL-Storm-Ocaml/issues/11): a.b.c navigation over supported Tape with retained source bytes. Resume debt only when it blocks that concrete experiment.
