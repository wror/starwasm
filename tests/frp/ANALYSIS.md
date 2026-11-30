# starwasm and the book's FRP

How the scenarios of *Functional Reactive Programming* (Stephen
Blackheath and Anthony Jones, Manning 2016) come out as starwasm reactive
programs. Each scenario is a test in this directory (run
`tests/frp.sh`; it isn't part of `test.sh`). Each test's header says
which section of the book it follows, gives a verdict, and explains in
its comments what differs. The verdicts:

- **direct**: starwasm says it as the book does, or as simply.
- **workaround**: it can be said, but differently or with more work.
- **gap**: starwasm can't say it. The test shows the nearest thing and
  what goes wrong.

This file goes chapter by chapter, then sums up (at the end) the gaps
and the tradeoffs between starwasm's approach and those the book
describes: Sodium, mainly, and RxJS, Kefir.js and Flapjax in chapter 6.

## The two models, in brief

The book's FRP has two types. A **stream** is a series of discrete
events. A **cell** is a value that changes over time and always has a
current value. Ten primitives build programs from them: `map`, `merge`,
`hold`, `snapshot`, `filter`, `lift`, `never`, `constant`, `sample` and
`switch`. Then there are the "operational" ones, which connect the graph
to the outside world (`send`, `listen`, `updates`, `value`, `split`,
`defer`). Every external input happens in a *transaction*. Within one,
all the effects are simultaneous, and a cell's new value can be seen
only from the next transaction.

starwasm has one kind of thing, the **reactive variable** (`x : expr`).
It always has a value: the closest thing to a cell. It is recomputed,
in source order, whenever something it reads changes. A *relation*
(`a x:`) is a reactive list of structs that members are added to or
replaced in. Inputs are standard input lines (or HTTP forms and gRPC
messages, through bin/starserve), and each line is one transaction.
There are no streams: an event is shown as the change of a lone
variable, which keeps the last event's value afterwards. A definition
that reads it is recomputed when it changes, and an implicit `id` tells
one event from the next (two identical events are two values). The
consequences of having no stream type come up again and again below.

## Chapter 1: Stop listening! (and appendix B, the six plagues)

| Test | Section | Verdict |
|---|---|---|
| c01_airline | 1.12, flight booking | direct |
| c01_plague1_order | B.1, unpredictable order | direct |
| c01_plague2_first | B.2, missed first event | direct |
| c01_plague3_state | B.3, messy state | workaround |
| c01_plague45_threads_leaks | B.4 and B.5, threads and leaks | workaround |
| c01_plague6_recursion | B.6, accidental recursion | direct (compile error) |

- **Lift** (airline): a definition reading two variables, `valid : dep <=
  ret`, is the book's `lift`, with less ceremony. There's no wrapper type
  and no lambda: the dependency is the expression itself.
- **Transactions** (plague 1): an input line is a transaction. Several
  assignments separated by `;` are applied together, and observers run
  once, after all of them. That is the book's fix for the cursor
  flicker. The test also shows the flicker when the same changes arrive
  as two lines, as two separate `send()`s would in Sodium.
- **Initialization** (plague 2): the first run evaluates the whole program
  top to bottom before any input is read, so nothing defined late can
  miss a value. That matches Sodium's initialization in one big
  transaction (book 8.3 and 14.4), with no API needed.
- **State machines** (plague 3): Sodium's shape works: merge the
  events, then accumulate with a pure step function. Here that is a
  merge (`event : connect ?? net ?? ack`) and a self-referencing
  definition (`conn : step(conn ...)`). Three things make it harder than
  in Sodium, and they recur in later chapters:
  1. **Events need a tag** (`kind`) to be told apart after a merge,
     because a merge passes the operand's value unchanged. In Sodium,
     you'd `map` each stream to its own constructor first.
  2. **A merge keeps one event per transaction**: the leftmost operand
     that changed. The test's "synchronous failure" line, `connect` and
     `net` failing on one line, loses the failure. Sodium's `merge`
     takes a function to combine simultaneous events (2.6.1).
  3. **A fold can't read other state safely.** If `step` read a lone
     variable as state (not an event), a change of that variable alone
     would re-run `step` on the last event, applying it twice. That's
     the "stale event" problem: Sodium's `snapshot` reads a cell
     *without* depending on it, and starwasm has no non-triggering read.
     The test avoids it by carrying the session count in the event.
- **Contagious None and `or`**: with contagious None (the default in a
  reactive program), `None or x` is None. A Sodium or plain-Starlark
  habit like `c = c or default` silently fails, and here it ended an
  update with "if: the condition is None". `c ?? default` is the right
  spelling. Similarly, a definition can only become None if it is
  written `... ?? None`. Otherwise the update is rolled back, as the
  first version of the leaks test found out.
- **Leaks and threads** (plagues 4 and 5): banished by construction:
  there is one thread, one update at a time, and no registration. The
  cost is that the graph is fixed at compile time. A part that is no
  longer wanted can only be guarded by state (`None if closed else ...`),
  and is still recomputed whenever what it reads changes (the test counts
  that). Sodium's garbage collection of unreferenced parts of the graph,
  and `switch` (chapter 7), have no equivalent.
- **Recursion** (plague 6): definitions can't write reactive variables,
  only input lines can, and a definition can read only what is above it
  (or its own previous value). So a dependency cycle doesn't compile.
  Sodium needs `CellLoop`/`StreamLoop` for forward references (2.9.1)
  and forbids `send()` inside a listener at run time. starwasm rejects
  the equivalent at compile time but has no forward reference at all:
  self-reference is the only loop.

## Chapter 2: Core FRP

| Test | Section | Verdict |
|---|---|---|
| c02_clearfield | 2.1, clearfield (stream, map) | workaround |
| c02_label_reverse | 2.5, label and reverse (cell, map on cells) | direct |
| c02_gamechat | 2.6, gamechat (merge, orElse) | workaround |
| c02_merge_simultaneous | 2.6.1, simultaneous events | gap |
| c02_merge_many | 2.6.2, collection variants of merge | direct |
| c02_redgreen | 2.7, redgreen (hold) | workaround |
| c02_translate | 2.8, translate (snapshot) | workaround |
| c02_spinner | 2.9, spinner (accumulator, forward reference) | direct |
| c02_snapshot_old_new | 2.9.4, does snapshot see the old value? | workaround |
| c02_nonegative | 2.10, nonegative (filter) | direct |
| c02_add | 2.11, add (lift) | direct |
| c02_never_constant | 2.5.2 and 2.12, constant and never | gap |
| c02_rt_read_state | 2.13, don't read outside state | direct (compile error) |
| c02_rt_modify_state | 2.13, don't modify outside state | direct |
| c02_rt_unique_id | 2.13, unique ID per message | direct |
| c02_rt_split | 2.13, tuple and split | direct |

How the ten primitives map. Seven are direct, or simpler than in
Sodium:

- **map on a cell, lift** (`total : f(a, b)`): a definition is a lift of
  any number of cells. There's no wrapper type or arity limit, and the
  code reads like ordinary code.
- **constant**: any non-reactive value.
- **accumulator** (hold + snapshot + CellLoop): a self-reference,
  `value : value + delta.d`. It reads the previous value, as Sodium's
  snapshot does, needs no forward-reference machinery and no explicit
  transaction (Sodium's `CellLoop` must be declared and looped in one
  transaction, 2.9.2), and gets the identity element as an implicit
  initial value.
- **filter**: a definition that keeps its previous value when the event
  doesn't pass (`down : mouse if mouse.type == "down" else down`).
  Keeping the value means not changing, so the event stops there.
- **unique IDs** (table 2.1): the implicit `id` of struct blocks is the
  counter that Sodium needs a `StreamLoop`, a hold, a snapshot and a
  split to make.

The rest are where the missing stream type shows:

- **map on a stream** is the first surprise (clearfield). A computed
  variable counts as changed only if its value differs, so mapping a
  click to a constant (`cleared : ""`) produces no event when the
  result is what it was. That's always the case for a constant: the
  naive clearfield never clears. The fix is to map events to struct
  blocks, whose implicit `id` makes every occurrence a new value, and to
  merge structs. Every stream map in later chapters has to follow this
  rule. It's easy to forget, and nothing reports it.
- **merge** is Sodium's `orElse` exactly (left wins). What's missing is
  `merge(s, f)`, which combines simultaneous events: in
  c02_merge_simultaneous, one click yields a deselect and a select, and
  the merged stream keeps only the deselect. Sodium's argument (2.6.1)
  is that forcing a decision at every merge is what makes merge
  compositional. starwasm makes the decision silently and always the
  same way. The workaround is to not split events that will be merged
  again: compute both changes from the click in one definition.
- **hold**: a merge of struct-mapped events already keeps the last
  event's value. But on the first run a merge is plain `??`, the first
  operand's value, so hold's initial value has to come from the
  operands having a "no event yet" value (`clicked: False`). There's no
  way to say "the initial value is X, then whatever the stream says".
- **snapshot** is the central gap. Every read is a dependency, so
  "capture the text when Translate is clicked" can't be said directly:
  a definition reading the text is recomputed as the user types. The
  workaround in c02_translate remembers the `id` of the click last
  handled in the block's own previous value, and recomputes only when
  the click's `id` differs. It works, but it's a pattern, not a
  primitive, and it depends on the event being a struct with an `id`.
  This is the same missing feature as plague 3's stale events: a read
  that doesn't trigger.
- **old or new value** (2.9.4): Sodium's snapshot sees cell values from
  before the transaction (hold's updates are applied at its end).
  starwasm's definitions see values already updated in the same
  transaction (source order), and only a self-reference sees the
  previous value. Neither is wrong. Sodium's rule makes loops
  well-defined and the order of definitions irrelevant. starwasm's rule
  is what a spreadsheet does, and needs no loops because there are none.
  But a program translated from Sodium can silently change meaning.
- **never** doesn't exist. A reactive variable that reads no other is a
  source, and standard input can set it, even when it's defined as a
  constant expression. "This input is never used" is only a convention.
  A related consequence: every source is part of the program's input
  interface, whether or not the author meant it to be.
- **Referential transparency** is enforced more than in Sodium.
  Functions can't refer to reactive variables (a compile error), the
  module is frozen after the first run (mutation fails at run time), and
  the type checker rejects definitions that mutate what they didn't make.
  Sodium (table 2.1) can only ask for discipline.

Two pitfalls found here, in starwasm itself:

1. **A placeholder field silently unsets a variable.** On the first run,
   a self-reference reads the identity. If a struct field ends up
   holding it (`text: latin.text` when nothing set it), then with
   contagious None the variable is quietly *unset*, and everything that
   reads it, observers included, is skipped, with no message.
   c02_translate had to write `latin.text if latin.text else ""`. With
   `--nocontagiousnone`, the same program prints
   `<built-in function _identity>`. A warning, or treating the identity
   in a field as a None error with the usual `xError` report, would make
   this visible.
2. **Shadowing a builtin turns into a self-reference.** `reversed :
   "".join(reversed(...))` reads the variable itself (the identity), not
   the builtin, and fails with "_identity: got 1 arguments, want 0".

## Chapter 3: Some everyday widget stuff

| Test | Section | Verdict |
|---|---|---|
| c03_spinner_widget | 3.1, SSpinner as a standalone widget | gap |
| c03_form_validation | 3.2, form validation | workaround |

- **No reusable reactive components.** This is the biggest structural
  gap so far. Sodium's `SSpinner` is a class: FRP logic packaged with
  inputs and outputs, instantiated any number of times. In starwasm,
  reactive variables exist only at the top level of the main file;
  functions can't refer to them, and loaded modules can't define any.
  So two spinners are two copies of the definitions, with every name
  changed. Only the pure step function can be shared. The book's
  modularity chapter (4.9 and 4.10) and the game characters of chapter
  7 depend on exactly this.
- The spinner itself is easy once events are tagged, merged and folded
  into the text (`text1 : step(text1 ..., ev1)`). The book's
  `StreamLoop` (the text set from a value computed from the text) is
  just a self-reference.
- **Form validation** works and is shorter than the book's, because a
  definition can compute a whole list of validation results in one
  comprehension. But because a loop can't make reactive variables, the
  four email fields are one reactive list. An input sets all of them,
  as a whole form posted at once would, and changing one email
  recomputes every row. A relation with a member per field doesn't help:
  a lone definition reads only a relation's current member, never the
  whole list (only observers do). That will matter again whenever a
  computation needs all the members of a collection (chapter 7's games,
  chapter 12's junction).

## Chapter 4: Writing a real application (the petrol pump)

| Test | Section | Verdict |
|---|---|---|
| c04_lifecycle | 4.4, LifeCycle | direct |
| c04_pump | 4.6 to 4.11, the complete pump | workaround |

- **The whole pump works**, in about 150 lines, about the size of the
  book's logic without its `Inputs`/`Outputs` boilerplate. c04_pump
  checks:
  - liters from pulses times calibration;
  - the price captured at the start of the fill, unaffected by a price
    change during it;
  - the point-of-sale lock (other nozzles are ignored while filling and
    while waiting for the point of sale);
  - the keypad's three-digit limit and its beeps;
  - the preset's slow-down and stop, and the keypad locking once slow;
  - the two beep sources merged;
  - the sale sent at hang-up.
- **The lifecycle is simpler than the book's.** The nozzles carry their
  fuel, so one merge and a fold with a phase guard replace whenLifted,
  whenSetDown, three orElses, a filterOptional over a snapshot and a
  CellLoop. A pure step function with explicit phases is easy to read,
  and the book itself moves this way in 4.8 (`Phase` and `gate`).
- **But it's one flat program.** The book's argument in 4.9 and 4.10 is
  modularity: Keypad is a module with explicit inputs and outputs, which
  makes it reusable (a silent keypad drops its `sBeep`) and testable
  (chapter 11 unit-tests it). starwasm can't package reactive logic
  (chapter 3), so the keypad is a step function plus top-level wiring.
  The step function is reusable and testable as plain code; the wiring
  isn't.
- **Cycles need the self-reference trick.** Sodium's `keypadActive` is a
  `CellLoop`: Preset computes it from the keypad's value, and the keypad
  reads it through `gate`. starwasm has no forward references, so the
  keypad's fold computes "active" itself from its *own previous* value.
  That's the right semantics (Sodium's snapshot of a loop also sees the
  old value), but now the keypad's fold reads dollars and liters, so
  every pulse re-runs it on the last key. It has to remember which key it
  last applied, the same stale-event problem as in plague 3 and
  translate. In general, the trick for a cycle widens the fold's
  dependencies, and every widened dependency is a new chance of applying
  a stale event twice.
- **Optional has no counterpart.** With contagious None, None means
  "something went wrong", and `x == None` doesn't compile. "No fill" is
  fuel 0. That's fine here, but a value that can legitimately be absent
  needs a sentinel, or `?? None` everywhere it flows.
- **A silent, total failure** (a starwasm pitfall). The first version of
  `sale` was a filter, `make_sale(...) if pos.phase == "POS" else sale`.
  Before the first sale, its fallback (its own previous value) doesn't
  exist. So every update that recomputed it produced a None, and the
  *whole update* was rolled back: the nozzle lift, the price change,
  everything. The pump never started. Nothing was printed to stderr: the
  only trace was a member of `saleError`, which nothing read. Atomic
  rollback is the right policy, but an update rejected for a reason no
  program reads should at least be reported on stderr. The fix was an
  explicit initial value (`NO_SALE`).
- **Output streams** (the beep, the sale) are values that change once
  per event, printed by observers. An observer re-runs whenever
  anything it reads changes, though, so the display line repeats when
  the keypad records an ignored key. That's the calming problem the
  book solves in 12.1.
- Minor: starwasm's `%` doesn't support `%.2f`; the test formats money
  by hand.

## Chapter 5: New concepts

| Test | Section | Verdict |
|---|---|---|
| c05_compositionality | 5.3, lack of compositionality illustrated | gap |

The chapter is mostly argument (caches and the von Neumann machine,
compositionality, immutability). Its one concrete scenario is the
drawing program's cursor, fixed in FRP by
`sSelected.merge(sDeselected, append)`, which keeps both of a click's
simultaneous events. The direct starwasm translation (merge the two
event variables, fold them into the set of selected items) loses the
deselect, and the triangle stays selected forever. The chapter's thesis
is that how simultaneous events combine must be decidable locally, at
the merge. starwasm's merge decides it locally too (leftmost wins), but
offers no other choice, so any combination other than "drop all but
one" has to be designed around the merge, not expressed with it.

On immutability (5.5): starwasm gets it largely for free. Struct values
are immutable, the module is frozen after the first run, and the type
checker rejects definitions that mutate what they didn't make.
