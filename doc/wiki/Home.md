# HAL-Storm Wiki

[Русский](Home-RU) · [Home](Home) · [Русская главная](Home-RU)

HAL-Storm is a universal computational and communication engine being developed in OCaml. Its primary engineering priority is high-performance binary RPC. HTTP, Protobuf, dynamic RPC, structural computation and composable automata are complementary directions. JSON is one input format, not the architectural center.

This is project positioning, not a claim that these capabilities are all implemented. Internal Structural Tape and a future schema-free dynamic wire format are separate design questions; Tape is a candidate foundation for a functional alternative to schema-first Protobuf, not an already defined wire protocol.

The parser-infrastructure prototype checkpoint is closed with intentional technical debt, not certified for production. The active stage is [Structural Tape Engine & Dynamic Binary RPC](https://github.com/kshakirov/HAL-Storm-Ocaml/milestone/3).

- [Architecture](Architecture): what the code does now.
- [Engineering Decisions](Engineering-Decisions): ADR registry and history.
- [Roadmap](Roadmap): tracks A/B/C and the first navigation experiment.
- [Technical Debt Register](Technical-Debt): deferred work and return conditions.
- [Milestone Transition Audit](Milestone-Transition): evidence, issue disposition and limitations.
- [Research](Research): the independent research program.

Start with [issue #11](https://github.com/kshakirov/HAL-Storm-Ocaml/issues/11): navigate a.b.c over a supported Tape. Parser debt is not a blanket prerequisite. Audit date: 2026-12-08.
