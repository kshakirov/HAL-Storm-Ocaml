# ADR-0003 — JSONPath Execution over Structural Tape

[Русский](ADR-0003-JSONPath-Structural-Tape-RU) · [Engineering Decisions](Engineering-Decisions)

Project: HAL-Storm-OCaml

Milestone: Structural Tape Engine & Dynamic Binary RPC

## Context

Traditional JSON processing commonly builds an object representation before running queries. For intensive stream processing, including small documents where only a few fields are needed, object allocation, associative structures, key hashing, memory use and garbage collection are potential overheads.

HAL-Storm uses Structural Tape, a linear structural representation produced by its parser. These costs motivate experiments; they are not measured superiority claims for HAL-Storm.

## Decision

Proposed decision; Draft status.

### Execution foundation

Implement a simplified JSONPath subset directly over Structural Tape, without an intermediate JSON object model. JSONPath defines query semantics; Tape provides the physical execution space. Execution moves a cursor through Tape indices, inspects tags and follows structural links.

### Computational primitives

#### One-level child search: `$.d`

Search only the immediate keys of the selected object.

| Entry | Cursor operation |
|---|---|
| Atom Key | Compare key name |
| Atom Value | Advance to the next entry |
| OpenObject | Jump to link + 1 |
| OpenArray | Jump to link + 1 |
| CloseObject | Stop searching |

Skip nested contents without traversing them. The first experimental primitive is `search_key_one_level`.

#### Recursive search: `$..c`

Nesting has already been flattened into Tape order. Scan the relevant Tape interval, inspect each tag, compare names for Atom Key and register matches. No nesting traversal stack is required. Recursive query semantics can therefore use a nonrecursive traversal of the representation.

#### Array selection: `$.items[1]`

Move through immediate array elements sequentially, skipping nested containers via structural links. The concrete implementation is a separate engineering study.

### Composition

Represent a complex query as elementary operations. For `$..c.d.b.item[1]`:

RecursiveSearch("c") → ChildSearch("d") → ChildSearch("b") → ChildSearch("item") → ArrayIndex(1).

Each operation consumes the previous results. Operations use Tape indices, not copied source data. With multiple results, apply the next operation to each. Exact primitive contracts and result-set representation remain experimental design questions.

### Execution modes

1. **Persistent Tape:** run one or more queries over a complete Tape.
2. **Streaming Tape:** execute while Tape grows. If query semantics permit, stop building further structure once enough results exist. Ending structural parsing does not necessarily end transport-message consumption. Unfinished links need separate investigation.
3. **Specialized Streaming Automaton:** research composition of parser and search automata for a known query, extracting selected information without necessarily building the full Tape.

The latter modes are prospective directions, not implemented capabilities or settled designs.

## Rationale

Avoid an intermediate object model and additional indexes without demonstrated need. Use Tape links, minimize copying/allocation, keep primitives independent of transport, compose simple operations, and explore streaming and early completion. Aim for work driven by application information needs rather than obligatory full-document materialization.

## Consequences

### Engineering studies

Proceed through one-level key search, recursive key search, array selection, primitive composition, JSONPath operation-sequence execution, streaming execution, early completion and performance measurement. Do not implement a full JSONPath language parser before investigating the basic execution primitives.

### Experimental evaluation

Measure query time, visited Tape entries, allocations, memory, throughput, per-message cost and behavior with many simultaneous connections. An object-model implementation may serve as a control experiment without becoming part of HAL-Storm's architecture.

### Limits

Full RFC 9535 compatibility is not the current objective. Preserve the existing source-byte string comparison contract. Filters, slices and wildcards are deferred. Streaming over unfinished links requires separate research. Performance advantages require measurements.

JSONPath is the first practical language for structural computation over Tape, not the final purpose of the engine. Primitives may later support Mini-Refal, structural Markov algorithms and Dynamic RPC.

### Implementation evidence, 2026-12-11

`test/test_json_path.ml` contains the first `search_key_one_level`: bytewise source-key comparison including quotes, atom traversal and OpenObject skipping through link + 1. The example prints index 8 for key "d". There is no assertion of that search result yet. OpenArray skipping, recursive search, array selection and composition are not implemented.

The parser has moved into `lib/json_streaming_parser.ml`. All five currently configured test executables build and pass; this does not establish all proposed execution modes.

## Status

Draft — 2026-12-11. This is the user's first ADR draft, not a full JSONPath specification or acceptance of all execution designs. Primitive contracts, result sets, incomplete structural links and early-completion mechanisms remain open. The study sequence is a working perspective. Related: #11, #9, milestone #3. ADR-0001 and ADR-0002 are unchanged.
