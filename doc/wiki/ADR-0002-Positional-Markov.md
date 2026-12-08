# ADR-0002 — Positional Markov rules for JSON string boundaries

[Русский](ADR-0002-Positional-Markov-RU) · [Engineering Decisions](Engineering-Decisions)

## Context

The JSON Tape parser needs a source-byte range for a string without building a decoded object. The current matcher scans positions left to right, tries rules in list order at each position and mutates shared Cstruct memory on ordinary matches. A possible one-byte backslash rule makes the prototype's one-byte-pattern termination test ambiguous.

## Decision

- Keep rules as pairs of Cstruct pattern and replacement. Patterns are nonempty and initialized outside the scanning loop.
- Scan left to right; at each position choose the first matching rule in list order. After an ordinary replacement, retry rules at the same position; advance one byte when none matches. This is our positional variant, not a claim of equivalence to the classical global rule-priority algorithm.
- Ordinary rules use nonempty replacements of exactly the pattern's byte length. Their replacements must not cause endless reapplication at the same position.
- An empty replacement marks a terminal rule: report the match and stop without replacing or deleting its pattern. This supersedes the prototype's pattern-length test. Empty replacement is metadata in this contract, not a deletion operation.
- For the current JSON string rule set, escaped quote and escaped backslash rules precede the terminal unescaped quote rule, which is last in the list. Enter after the opening quote. Stop at the first unescaped closing quote; leave later input untouched.
- Track original-byte positions. The current result is the terminal quote position plus a view starting at that quote; range/consumption conversion must explicitly account for the caller's starting offset and inclusion of both quotes.
- Use in-place mutation with reverse restoration, not a full string copy. The caller grants exclusive access to the buffer for the whole operation, including pauses.
- Rewrite escaped quote to bytes `0x01 0x02`, and escaped backslash to `0x01 0x01`; reverse rules restore these pairs. Absence of raw marker bytes in the original input is the caller's precondition, not a validation performed by this matcher.
- Pass all currently available bytes within a configured limit. If no terminal quote is found, return `NeedsMoreData` and retain the transformed buffer. The caller appends more bytes to the retained storage and retries from the opening quote using the saved parser context. A boundary backslash remains available for recognition on that rescan; no separate partial-pattern continuation rule is required for this model.
- On success, restore only the recognized string range before returning it to its owner. The reverse pass has no terminal quote rule: it scans a range whose boundary is already known. On cancellation or final failure, the owner must restore or discard the retained buffer before exposing it as original JSON. Buffer growth/copy policy, limit enforcement and EOF/cancellation handling belong to the caller and are not yet implemented.

## Rationale

Equal byte lengths preserve offsets. Cstruct subviews share storage, so replacement starts at offset zero of the matching view; the absolute position is not added again. Using the empty right side distinguishes terminal behavior without a third rule field while retaining ordinary one-byte patterns.

## Consequences

Implemented: empty-right-side termination, equal-length control-marker substitutions, reverse restoration and integration for string values in objects and arrays. Tape records include both quotes. Completed array strings use ReadingCommaOrClose; separators preserve their recorded length.

A resumption test uses one backing buffer, stops with NeedsMoreData before a closing quote, retains prior substitutions, appends the remaining bytes and retries from the saved opening quote. It splits an escaped-backslash pair across the two portions and verifies all Tape entries, no duplicate records and full restoration. This verifies a caller-driven two-call scenario, not a complete socket buffering layer or arbitrary chunk equivalence.

Tests also cover quoted separators and escapes, whitespace after array strings, and literal AA/BB surviving round-trip restoration. Current subview creation and record allocation remain; no zero-allocation claim is made. Repeated rescanning from the string start can be quadratic for one-byte additions. A configured size limit bounds memory requirements but does not remove this repeated-work cost.

### Resolved fork: ownership and mutation

| Option | Outcome | Reason / cost |
|---|---|---|
| Copy the string/input and rewrite the copy | Not selected for the current experiment | Extra full-string storage and copying |
| Rewrite retained storage and restore | Selected 2026-12-08; discussed and agreed 2026-12-01 | Reuses storage; requires exclusive ownership, reversible markers and restoration before exposure |

This supersedes the original open fork; its alternatives are retained above as decision history. Pauses deliberately do not restore: the caller retains ownership and the transformed bytes. Successful recognition restores the known range. A real transport accumulator, limits, true EOF/final failure cleanup and broader input validation remain open implementation work. Root strings and escaped object keys are outside this change.

## Status

Accepted 2026-11-27; ownership fork resolved and implementation evidence updated 2026-12-08. Positional string recognition/restoration and the tested pause/resume scenario are implemented. The production caller and general streaming completion remain incomplete. Related: issue #6, JSON Tape #9 and array issue #10. ADR-0001 is unchanged.
