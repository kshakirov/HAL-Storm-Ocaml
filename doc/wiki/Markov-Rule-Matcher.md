# Positional Markov

[Русский](Markov-Rule-Matcher-RU) · [ADR-0002](ADR-0002-Positional-Markov)

Rules are Cstruct pairs. Positions are scanned left to right; rules at each position follow list order. Nonempty equal-length replacements mutate shared memory and retry the same position. An empty right side marks terminal recognition without deletion.

Escaped pairs become `0x01 0x02` and `0x01 0x01`. Success reverses substitutions over the known range; pauses retain substitutions in the buffer. The caller owns it exclusively and guarantees no original raw marker bytes.

Object and array string values are integrated. Tests cover Tape ranges, quoted separators, whitespace after array strings, preservation of AA/BB and resumption in the same buffer with a split backslash pair. A transport accumulator and limits/EOF/cancellation handling remain unimplemented. Rescanning and view allocations remain; zero overhead is not established.
