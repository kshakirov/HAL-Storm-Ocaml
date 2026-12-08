# Research

[Русский](Research-RU) · [Home](Home) · [Русская главная](Home-RU)

These are open questions, not accepted engineering decisions.

| Direction | Next evidence |
|---|---|
| Positional Markov rules | Empty-replacement termination and tested string ranges implemented; expand edge-case coverage; issue #6 |
| String boundaries across windows | In-place rescan after append selected; implement transport accumulator, limits and true EOF cleanup |
| Whitespace and atom completion | Exclude trailing whitespace from atom ranges without discarding spaces inside strings |
| JSON Tape completeness | Verify additional nesting, separators, invalid inputs and arbitrary chunking; issues #9 and #10 |
| Allocation costs | Measure copied bytes, Cstruct view creation, context/frame allocation and matcher scans separately |
| Protobuf / DRPC | Complete partial field continuation, payload ownership and outer message framing; issue #8 |
| Formal correspondence | Align nuXmv transitions with actual parser and strengthen tested properties |
| Specialized application automata | Test whether protocol primitives compose into equivalent specialized recognizers |

ADR-0002 selects in-place reversible markers and exclusive caller ownership. Pauses retain mutations; success restores the recognized range.

The existing [Russian hypothesis](hypothesis) is preserved. Imported repository snapshots under `context/` are historical references, not current implementation documentation.

[The resolved ownership fork and pending caller work are recorded in ADR-0002](ADR-0002-Positional-Markov).
