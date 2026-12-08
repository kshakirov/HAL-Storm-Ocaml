# Research

[Русский](Research-RU) · [Home](Home) · [Русская главная](Home-RU)

An independent program alongside engineering, not a backlog restricted to parser completion:

- Automata theory and composition of computational primitives.
- Positional Markov algorithms and their relation to classical rewriting.
- Structural computation, matching, Mini-Refal and transformations over ranges.
- Internal Tape versus dynamic binary serialization without a predefined schema.
- Machine learning and its possible relationship to HAL-Storm's computation models; no ML design or capability is claimed.
- Philosophy of computation and constructive accounts of computational meaning.
- Formal verification and implementation/model correspondence.
- Performance research: allocation, copying, specialization and mapping to hardware.

[ADR-0002](ADR-0002-Positional-Markov) fixes the current positional string experiment, not a general theory or wire format. The [historical hypothesis](hypothesis) remains available. Open implementation limits are in [Technical Debt](Technical-Debt); next experiments are in [Roadmap](Roadmap).

Separate decisions are required for Tape/wire identity, layout/encoding, schema/type evolution, serialization ownership, RPC framing/API/errors/backpressure, navigation equality for escaped keys and future specialization. These are questions, not implicitly accepted designs.
