# Save formats 0, 1 and 2

Format 2 (stage S29) is format 1 followed by a SHA-256 of all that precedes it. It is checked
before anything is read, so a save that is cut short or has a bit turned is refused; formats
0 and 1 still load. Every count in a save is checked against the bytes left in the file
before anything is allocated (`Reader::fits`). The rest of this page describes what all three
hold.

A save is a snapshot taken between two steps. It holds everything needed to continue the
run, and nothing that can be recomputed. The implementation that defines it is
`crates/core/src/save.rs`. The guarantee below is tested against the engine itself
(`crates/core/tests/save.rs`).

Related: [engine contract](00-engine-contract.md).

## Guarantee

Loading a save into the model it was made with and continuing gives exactly the run that
was never interrupted: the same state hash on every later step. A save taken straight
after loading is byte for byte the save that was loaded.

Format 1 (stage S7.0) also lets a save follow the model when its files change: see
"Loading into a changed model" below. The engine writes format 2 and reads all three.

## What is stored

- the hash of the model the run belongs to;
- the seed and the number of completed steps;
- the state hash at the time of saving;
- the resolved value of every parameter (after presets and overrides);
- the persistent state: every lever, account, state and `prev()`-read variable or flow,
  which is exactly the set the state hash covers, in the same order.

Not stored: the model, data columns, values recomputed each step, and commands still to
come. A session that resumes supplies its remaining commands again.

## Layout

All integers are little-endian. Text is UTF-8 preceded by its length in bytes as a `u16`.

| Field | Encoding |
|---|---|
| magic | the 8 bytes `PSIMSAVE` |
| format | `u32`, currently 2 |
| engine version | text, informational |
| model hash | 32 bytes |
| seed | `u64` |
| steps completed | `u64` |
| state hash | 32 bytes |
| parameter count | `u32` |
| each parameter | name (text), type (`u8`), value; a dimensioned parameter (format 1 models) has type 3, 4 or 5 (whole, real, true/false), then a count (`u64`) and that many values in row-major order |
| value count | `u32` |
| each value | name (text), type (`u8`), shape (`u8`), count (`u64`), then `count` values |

Formats 1 and 2 then say what each value is:

| Field | Encoding |
|---|---|
| dimension count | `u32` |
| each dimension | name (text), member count (`u32`), each member (text) |
| entity count | `u32` |
| each entity | name (text), the SHA-256 of its record ids as little-endian `u64`s (32 bytes) |
| each value, in the order above | kind (`u8`: 0 var or flow, 1 lever, 2 account, 3 state), entity (`u32` index, or `u32::MAX` for none), dimension count (`u8`) and each dimension (`u32` index) |

Format 2 ends with the SHA-256 of every byte before it (32 bytes).

Type is 0 for a whole number, 1 for a real, 2 for true/false. Shape is 0 for one national
value (count is 1) and 1 for one value per record, or per cell of a dimensioned value in
row-major order. A whole number is 8 bytes two's complement, a real is the 8 bytes of its
IEEE 754 pattern, true/false is one byte.

## Loading

Loading fails, and nothing is resumed, when:

- the file does not start with the magic bytes, or its format number is unknown;
- it is of format 0 and its model hash is not the hash of the model it is being loaded into;
- it is of format 2 and its checksum is not that of its bytes;
- it ends early or has bytes left over;
- its parameters or values do not match the model's declarations by name, type, shape or
  record count;
- a value is outside its declared range;
- the state hash recomputed after loading differs from the one stored.

The last check means any change to a stored value is detected, whether from damage or
from editing.

## Loading into a changed model

Stage S7.0. When the model hash differs, a save of format 1 or 2 still loads, and the run carries
on with the new model:

- a new run is built for the model, with the save's seed, and parameters from the model
  at the scenario's preset and overrides, as for a new game (a model update brings its
  calibration with it);
- each of the model's persistent values takes the saved value of the same name, or of the
  name it had before a rename the model declares (`[renamed]`, model format 1), when the
  two are the same kind of element (var or flow, lever, account, state), belong to the
  same entity with the same record ids (by hash) or to the same dimensions with the same
  members in the same order, and have the same type;
- a lever whose saved setting is outside its new range is moved to the nearer end of it;
  any other carried value outside its range is not carried;
- everything else starts from its initial value, and saved values the model no longer
  has are dropped;
- the number of completed steps is the save's; the state hash is computed afresh.

The loader reports how many values it carried, which started again, which levers it moved
and which values it dropped or found under a new name; the client tells the player. A
format 0 save loads only into the model it was made with. These are the rules hot reload
already followed (engine contract), now shared by both.

## Not in the engine's save

Compression (the client's file has it, below), a command log (so that a save can also be replayed from the start), and mod
lists (the model hash covers the mods' files, stage S7.1).

## The client's file

What the interface saves is a session: the engine's save above, the same a month earlier, the
player's decisions, the history, the figures of the last two months, the last election and the table of effects
(`Session::save` in `crates/core/src/session.rs`, version 10; versions 0 to 9 still load). In
version 10 the engine's save of a month earlier stands right after the last one, as most of the
two is the same and they pack well side by side.

The client packs it (`crates/godot/src/pack.rs`):

| Field | Encoding |
|---|---|
| magic | the 8 bytes `PSIMPACK` |
| version | `u32`, currently 1 |
| length | `u64`, of the session before it was packed, at most 256 MiB |
| the session | its bytes, packed with ZSTD (Godot's `PackedByteArray.compress`) |
| checksum | the session's own last 32 bytes, its SHA-256 |

A file that does not begin with the magic is read as a session that is not packed, as the client
wrote it before. The effects table keeps each row's change; the cells of the dimensioned values
are left out, as nothing shows them. The command line (`polisim game --load`) writes and reads
sessions that are not packed, and does not read the client's packed file.
