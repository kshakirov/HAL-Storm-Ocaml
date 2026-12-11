# Architecture

[Русский](Architecture-RU) · [Home](Home) · [Русская главная](Home-RU)

HAL-Storm is a universal computational and communication engine being developed in OCaml. Its primary engineering priority is high-performance binary RPC. HTTP, Protobuf, dynamic RPC, structural computation and composable automata are complementary directions. JSON is one input format, not the architectural center.

This is project positioning, not a claim that these capabilities are all implemented. Internal Structural Tape and a future schema-free dynamic wire format are separate design questions; Tape is a candidate foundation for a functional alternative to schema-first Protobuf, not an already defined wire protocol.

## Current components

| Component | Evidence | Implemented / tested | Boundary |
|---|---|---|---|
| Eio + HTTP | `bin/main.ml`, `lib/parser.ml`, `lib/httpRequestParser.ml`, `test/test_parser.ml` | Explicit reads into a reusable per-connection buffer; HTTP offset state carried across windows; one request tested whole vs bytewise | Incomplete HTTP grammar/framing; not a compliant production HTTP server |
| Protobuf | `test/test_protobuf.ml` | Fields immediately delivered to caller-selected handlers; varint, payload hello, split length-varint with 130-byte payload, fixed32 1.5 | Not a general message decoder; no DRPC framing or complete fragmented payload ownership |
| Positional Markov | `lib/markov_parser.ml`, `test/test_markov.ml`, ADR-0002 | Ordered byte patterns, equal-length substitution, empty replacement as terminal marker, reverse restoration, AA/BB preservation | Generic rule termination and performance unproven; caller ownership preconditions |
| JSON Tape | `lib/json_streaming_parser.ml`, `test/test_tape_parser.ml` | Linked containers, source ranges, selected nesting, multiple values/fields, quoted values, whitespace after array strings, one two-call resumption | Library prototype; incomplete grammar and general continuation |

A first one-level key-search experiment in `test/test_json_path.ml` prints the index of "d" after skipping a nested object. A full JSONPath engine, dynamic binary format and complete RPC layer do not exist yet. See [Roadmap](Roadmap).

## Data and ownership

Recognizers move states and coordinates. Protobuf does not mandate collection of fields: the handler chooses immediate consumption or retention. Tape intentionally retains a structural index, not decoded JSON objects. Source bytes must remain available for later range access.

The HTTP transport reuses read windows. ADR-0002's string experiment instead retains exclusive access to an accumulating buffer through pauses, rescans the unfinished string, and restores reversible substitutions on success. This caller model is tested with two calls; it is not integrated with the socket transport. These ownership models must not be conflated.

Existing source retention, range conventions and measured limits are described in [Tape](JSON-Structural-Tape), [Markov](Markov-Rule-Matcher) and [Technical Debt](Technical-Debt). Zero-copy views do not establish zero allocation. The future wire representation remains a research question.

[Draft ADR-0003](ADR-0003-JSONPath-Structural-Tape).
