# Find the first field delimiter

A record starts with a selector byte. Its value chooses a tab (0), line
feed (1) or comma (2). Find the first occurrence of that byte in the
remaining payload and write its zero-based payload offset to one byte.
NUL and bytes above 127 are ordinary data. Offset 255 is a valid result.

## Interface and invariants

`find_delimiter(input, byte_count, unused_reference, output)` takes a
read-only byte span, its unsigned 32-bit length including the selector,
an unused pointer and a disjoint writable byte. Return 0 after one store.
Return 1 with no store if the selector is missing or unknown, or the
first 256 payload positions contain no match. The caller provides valid
pointers even for a zero-length input.

[Search.idr](Search.idr) constructs one `Program`. The helper examines the
current byte and either saves the answer or advances the cursor. When a
match is the final byte, evaluating the other branch would fail its checked
input read. A declared span ending immediately before that same byte must
fail. These paired cases check both branch behavior and byte bounds.

## Acceptance

Link each emitter's generated object with [check.c](check.c), a freestanding
Linux test caller. The caller places the expected delimiter itself at every
offset for all three selectors. It checks the return status, output byte
and both adjacent guards, including on failures. Zero exit means all cases
passed for that target. The caller provides no implementation of search.
This exercises the embedded structured representation directly. The
[ordinary Idriç version](../structured-functions/attempt.md) reuses the
same caller with the word test disabled.

## Other shared checks

Run `make verify` here for Thumb. The AArch64 driver imports the same
[Contract.idr](Contract.idr) and links this same caller. Each target runs
1,545 search calls. The driver also rejects 14 invalid programs through
the public emitter, including a missing helper in an untaken branch,
indirect recursion and a workspace product too large for a machine word.

A separate generated word test exercises wraparound, signed comparison,
shifts at 31, 32, 33, 255, 256 and 257, and potential collisions between
branch and table labels. An eight-term sum originally failed only when
right-nested on Thumb. Delaying the first local frees one register for
the remaining sum. Both groupings now produce 36. Right-nested subtraction
produces −4. A ninth operand subtracts this result from zero. This
forces the delayed left operand on both targets and must produce 4.
In local negative runs swapping the outer subtraction operands
on Thumb or removing the out-of-range shift correction on AArch64 caused
the caller to return 8 as expected.
