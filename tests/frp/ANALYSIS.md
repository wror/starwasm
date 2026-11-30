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
| c01_plague3_state | B.3, messy state | direct (was workaround) |
| c01_plague45_threads_leaks | B.4 and B.5, threads and leaks | direct (was workaround) |
| c01_plague6_recursion | B.6, accidental recursion | direct |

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
| c02_clearfield | 2.1, clearfield (stream, map) | direct (was workaround) |
| c02_label_reverse | 2.5, label and reverse (cell, map on cells) | direct |
| c02_gamechat | 2.6, gamechat (merge, orElse) | direct (was workaround) |
| c02_merge_simultaneous | 2.6.1, simultaneous events | direct (was gap) |
| c02_merge_many | 2.6.2, collection variants of merge | direct |
| c02_redgreen | 2.7, redgreen (hold) | direct (was workaround) |
| c02_translate | 2.8, translate (snapshot) | direct (was workaround) |
| c02_spinner | 2.9, spinner (accumulator, forward reference) | direct |
| c02_snapshot_old_new | 2.9.4, does snapshot see the old value? | direct (was workaround) |
| c02_nonegative | 2.10, nonegative (filter) | direct |
| c02_add | 2.11, add (lift) | direct |
| c02_never_constant | 2.5.2 and 2.12, constant and never | n/a (was gap) |
| c02_rt_read_state | 2.13, don't read outside state | direct |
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
| c03_spinner_widget | 3.1, SSpinner as a standalone widget | direct (was gap) |
| c03_form_validation | 3.2, form validation | direct (was workaround) |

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
| c04_pump | 4.6 to 4.11, the complete pump | direct (was workaround) |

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
| c05_compositionality | 5.3, lack of compositionality illustrated | direct (was gap) |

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

## Chapter 6: FRP on the web (RxJS, Kefir.js, Flapjax)

| Test | Section | Verdict |
|---|---|---|
| c06_connect_dots | 6.2.3, scan | direct |
| c06_line_stretch | 6.2.4, withLatestFrom | direct (was workaround) |
| c06_select | 6.3, BehaviorSubject (and Kefir, Flapjax) | direct (was workaround) |
| c06_glitch | 6.4.1, glitches in combineLatest | direct |
| c06_autocomplete | 6.6, autocomplete | direct (was gap) |

The chapter judges RxJS by Sodium's standards, so it's a useful mirror.
On the points where RxJS falls short, starwasm sides with Sodium, and on
the rest it sits between the two:

- **Glitches**: none (c06_glitch prints 101, 202, as Sodium does; RxJS
  prints 101, 102, 202). Definitions are recomputed once each per update,
  in source order (a topological order), and observers run after all of
  them.
- **Cells**: RxJS has no cell type, and simulates one with
  `BehaviorSubject`, `startWith`, or `withLatestFrom` (which "treats a
  stream as a cell" implicitly). starwasm is the opposite: everything is
  a cell, and streams are what's simulated. The book's table 6.1 (the
  plagues RxJS banishes) would read for starwasm: unpredictable order,
  missed first event, threading, leaking callbacks and accidental
  recursion are all banished (chapter 1). Messy state mostly is, except
  where stale events have to be handled by hand.
- **Hot and cold observables** (6.2.1): starwasm has only "hot" inputs
  (input lines), and a cold observable is just a list, so there's
  nothing to confuse. No test needed.
- **withLatestFrom and snapshot** (line-stretch, select) need the
  remembered-id pattern again, and they turned up two more rules for
  output events:
  1. A block recomputed for any reason gets a new implicit `id`, so it
     counts as changed and its observers re-run. An output event needs
     a `fresh` flag that's true only in the update the event happened.
  2. Partial updates keep a field whose dependencies didn't change.
     So the `fresh` flag must read *everything* that can recompute the
     block. In c06_select, a flag reading only `ok` stayed `True` when
     the selection changed, and the alert repeated. The fix,
     `... and selected != ""`, is a dependency written only to force a
     recomputation. Both rules are easy to get wrong, and nothing reports
     a mistake: the program just prints a stale event again.
- **I/O**: RxJS's `Observable.create(...).publish()` is how I/O enters
  the graph (6.5). In starwasm it's the host's job: standard input,
  bin/starserve's forms, and gRPC, where an outgoing call is a new
  member of a relation `M_call` and a reply a member of `M_reply`.
  c06_autocomplete uses that shape, with replies given on standard input
  as a test would. It keeps the book's rule of a strict line between
  logic and I/O, structurally: the program can't do I/O.
- **calm** comes free: a computed variable counts as changed only if its
  value differs, so the autocomplete never repeats a lookup. (The flip
  side is the clearfield problem of chapter 2: the same rule swallows
  repeated events.)
- **Time is the gap.** `debounce(100)` needs a clock. starwasm has no
  clock and no timers: "the user stopped typing for 100 ms" has to be an
  input the host sends. The logic can react to it, but can't ask for it.
  Chapter 9 makes this worse.

## Chapter 7: Switch

| Test | Section | Verdict |
|---|---|---|
| c07_sample | 7.1, sample | direct |
| c07_tv_remote | 7.2, switch: the TV remote | direct (was workaround) |
| c07_zombies | 7.3 to 7.5, zombies: characters, a bite, creation and destruction | direct (was workaround) |
| c07_drag_invalid_states | 7.8, removing invalid states (flatMapLatest) | direct (was gap) |
| c07_screens | 7.9, switching between screens | direct (was workaround) |

This is the chapter where the two designs part ways. `switch` lets FRP
build FRP: the graph changes as the program runs. A starwasm program's
graph is fixed when it compiles: reactive variables are named,
top-level and finite, and there are no cells of cells.

- **sample** is an observer, when it's used for reading the result
  (paint). Inside a definition it would be a snapshot, which every read
  isn't (chapter 2).
- **The TV remote** works when the channels are known in advance:
  `[fuzz, one, two][button.channel]`. But the screen reads every
  channel, so it's recomputed when a channel that isn't shown changes
  (c07_tv_remote counts that), and every channel is always computed.
  "Only the active logic consumes resources" (7.2) can't be had.
- **The zombies** come out as the classic game loop: the characters are
  data (a list of structs), and the game is one fold over tick events.
  A bite changes a character's `kind` (the book needs `switchC` and
  `switchS` of a held module). Creation and destruction are list
  operations (the book accumulates maps of cells and streams, re-merged
  on every change: section 7.6 is about making that scale). This is
  simpler and probably faster than the book's version, but it gives up
  what the chapter is selling: each character's logic and state
  packaged together, written as independent FRP. Here all character
  logic is one step function, which is the state-machine style FRP
  promises to replace. It's tolerable because Starlark is a fine
  language for step functions; it would not be for many characters
  types with rich behavior.
- **Invalid states** (7.8): with `flatMapLatest`, the dragging logic
  exists only while dragging, so it can't run in the wrong state. In
  starwasm the drag is a fold, the state "not dragging" is always
  representable, and every case checks it, as the book's listing 7.11
  does ("Careful! Make sure you're dragging!"). There's no way to bring
  logic into existence on an event.
- **Screens** (7.9): the book's advice, gate inputs to the visible
  screen, keep a screen's state by holding its outputs, stop the game
  clock while paused, is natural here because everything is one fold:
  the state of an inactive screen is just a field, kept by default, and
  "a new game" is resetting it. What's lost is that each screen's logic
  can't be a separate unit, and nothing is ever freed: the book's
  garbage collection of a discarded screen's logic has no counterpart.
- **Big merges** (7.6) and the RxJS version of the game (7.7) don't
  arise: there are no dynamically built merges. A dynamic collection
  is a list inside one variable, so its cost is the step function's,
  linear in the number of characters per tick.

The cost of this design shows in the summary: the book's four uses of
switch (dynamic characters, transformation, invalid states, screens)
all come out as "make it data and fold over it". That works, often in
less code, but it means that the reactive part of a starwasm program is
flat: structure that changes over time lives in values, and the
reactive graph only connects inputs to those values. A starwasm-native
answer would be keyed collections that a definition can map over, with
a per-member definition (relations come close; see chapter 12).

## Chapter 8: Operational primitives

| Test | Section | Verdict |
|---|---|---|
| c08_stream_send_listen | 8.1.1, send and listen on a stream | direct (was workaround) |
| c08_multi_send | 8.1.2, several sends in one transaction | n/a (was gap) |
| c08_cell_send_listen | 8.1.3, send and listen on a cell | direct |
| c08_updates_value | 8.4, updates and value | direct (was workaround) |
| c08_split | 8.5, split | direct (was gap) |
| c08_defer | 8.5.1, defer | workaround |
| c08_addressing | 8.6, scalable addressing | direct |

- **The interface to the outside world is fixed**, and that's mostly a
  strength. `send` is an input line (or a form, or a gRPC message), and
  `listen` is an observer. The book's rules for listeners (no `send`
  inside one, no blocking) hold by construction: an observer can't
  assign a reactive variable, and does no I/O but printing. Listing
  8.5's trap (listening outside a transaction misses the current value)
  can't happen: an observer always runs on the first run with the
  current value. But there's no way for the *program* to choose its
  inputs and outputs. They're whatever the host offers (stdin, stdout,
  HTTP, gRPC).
- **Repeated sends collapse again** (c08_stream_send_listen): sending 3
  twice prints `x + 1: 4` once, because the mapped value didn't change.
  The struct-mapped version prints it twice, as Sodium does.
- **Combining sends in one transaction** (8.1.2) is a gap. A variable
  assigned twice on one line keeps the last value (Sodium's default),
  but a sink can't be given a combining function (Sodium's 1, 12, 100
  comes out as 1, 7, 100), and a transaction can't span input lines:
  there's no `Transaction.run` for the host to group several inputs.
- **updates and value** (8.4): every observer is `value(x)` in a
  transaction. `updates(x)` (steps, not the current value) needs a
  guard that skips the first run. One real difference: Sodium's
  `updates` doesn't filter equal values, but a starwasm computed
  variable only steps when its value changes. That's Sodium's `calm`,
  built in and always on for computed variables, and never on for
  assigned ones.
- **split** (8.5) is a gap: an update can't spawn further transactions.
  A packet of commands has to be folded within one update, and anything
  downstream sees one update per packet, with the intermediate results
  in a list.
- **defer** (8.5.1) isn't needed, for an interesting reason. The book's
  problem comes from Sodium's implicit delay: a cell's new value is
  visible only in the next transaction, so a retry has to be deferred to
  see `idle` set. starwasm's definitions see values computed earlier in
  the same update. But here `idle` and `send` form a cycle (the gate
  reads `idle`, and sending clears it), so they become one fold, and the
  step function just does the two things in order. That's the
  sequential style the book says FRP makes awkward ("wooden teeth",
  8.5.1), and a step function is a natural place for it.
- **Addressing** (8.6) is better than Sodium's. A relation is a keyed
  collection, and a relation reading another routes by key: a bite with
  a `human_id` updates only that human's member. In Sodium each
  character filters all bites (O(N²)), and the fix is a custom primitive
  or a tree of switches. (The runtime scans the members to find the
  key. The program states the routing, and an index could make it
  O(1).)
- **The silent rollback, a third time.** c08_addressing first did
  nothing at all: before the first bite, `bite.human_id` read None, so
  every update creating a person was rejected and rolled back, recorded
  only in `humanError`. The documented fix is `bite.human_id ?? 0`. The
  rule is reasonable, but because nothing is printed, a program that's
  missing one `??` just stops responding.

## Chapter 9: Continuous time

| Test | Section | Verdict |
|---|---|---|
| c09_fwoomph_cross | 9.2, position as a function of time | direct (was workaround) |
| c09_periodic | 9.4, measuring time: a periodic timer | direct (was gap) |
| c09_bounce | 9.4.3, the bouncing ball | direct (was workaround) |

- **"Rasterizing time" works.** Definitions are functions of a `time`
  variable, and whoever sends the time samples the animation at any
  rate, as Sodium's animation loop does. The model has no notion of a
  frame. What's missing is the `TimerSystem`: time is an ordinary input,
  and the program can't say how time flows or request a frame.
- **Alarms are the gap.** Sodium's `TimerSystem` lets logic ask for an
  event at a future time, and fires it then (`periodic`, and each
  bounce). A starwasm program can't ask for anything: it can only notice,
  on the next input, that the time has passed. In c09_periodic the
  1000 ms alarm fires at 1013 (the next main event), the 3000 ms one at
  3984, and the 4000 ms one not at all. That's the same missing piece as
  `debounce` in chapter 6, and it's the most consequential gap for real
  programs: timeouts, retries, polling and animation all need it. A
  minimal fix would be for a program to *output* its next wake-up time
  (a reactive variable the host reads, like `M_call` for gRPC) and for
  the host to send a tick then. That keeps all I/O in the host, as now.
- **The bouncing ball** shows how far plain functions get. The book's
  `Signal` (a quadratic from a start time), its integral and its solver
  (`when`) carry over as ordinary Starlark functions; Starlark has no
  `sqrt`, so the test has a Newton's-method one. The ball is a fold over
  time samples: each sample applies every bounce due by then, each at
  its exact time, before sampling the signals. So the motion is exactly
  the book's, whatever the sampling rate. But the bounce *event* is only
  known at the next sample, so anything that should react to a bounce at
  the moment it happens (a sound) is late.
- The book's design note applies with extra force here: Sodium keeps a
  cell's steps unobservable so that continuous cells make sense, and
  `updates` (used by `integrate`) is allowed only where it doesn't
  expose steps. starwasm makes every step observable (an observer runs
  on each change), so continuous time can only ever be a convention:
  `time` is a stepped input like any other.

## Chapter 10: Battle of the paradigms

| Test | Section | Verdict |
|---|---|---|
| c10_battle | 10.1 to 10.3, drag-and-drop, axis lock, Shift redraws | direct (was workaround) |

The book writes drag-and-drop three ways (classic state machine, FRP
with `switchS`, actors) and adds two features. Its verdict: actors fit
this problem best (a drag is a sequence), FRP wins on invalid states
(the drag logic exists only while dragging), and the classic version
needs an explicit "am I dragging?" check.

A starwasm drag lands between the classic version and FRP:

- **The drag is a fold** with an explicit "not dragging" state, as in
  the classic version. There's no `switch` to remove the invalid state
  (chapter 7).
- **But the display is a lift.** The document as shown is a function of
  the fold and the Shift state, so 10.3, "pressing Shift moves the
  element at once", needs no code. In Sodium it needs
  `Operational.updates` of a lift (breaking the non-observability of
  steps) or two snapshots merged, and in the classic version an extra
  field and an `updateMove()`. This is where "everything is a cell" pays
  off: any combination of current values is a lift.
- **Where it costs**: committing the drop needs the lock, so the fold
  reads `shift` too (a separate "committed document" definition would
  form a cycle through the display). A Shift change then re-runs the
  fold on the last mouse event. That's harmless here only because every
  branch of the step function is idempotent, and nothing checks that.
  This is the stale-event problem again, in its most innocent form: a
  fold must either read only events, or be idempotent in its last event.
- On the book's question of sequence (the actor version reads best
  because a drag is "wait for down, then moves until up"): a starwasm
  step function is sequential code, but it's re-entered once per event,
  so a sequence becomes states, as in the classic version. Neither
  starwasm nor Sodium has the actor's "block until the next message"
  shape.

## Chapter 11: Programming in the real world

| Test | Section | Verdict |
|---|---|---|
| c11_lookup | 11.1, an I/O action: dictionary lookup, busy, errors | direct (was workaround) |
| c11_promise | 11.2, promises: early, late, lift | direct (was workaround) |
| c11_map_viewer | 11.2.1 and 11.2.2, map viewer, the spark idiom | workaround |
| c11_unit_test | 11.4, unit-testing the keypad | direct (was workaround) |

- **I/O as the host's job** is starwasm's strongest structural match to
  the book's advice, "keep I/O out of the logic". The book's I/O action
  (`Stream<A> -> Stream<B>`, the result in a later transaction) is
  exactly bin/starserve's gRPC shape: a new member of `M_call` is a
  request, and its answer arrives later as a member of `M_reply` or
  `M_failure`. Errors are values, as the book recommends, and the
  failure relation is the variant type it wishes Java had.
- **But c11_lookup took three tries**, and each failure was silent:
  1. A click while busy was ignored, but stayed the last click. When the
     reply cleared `busy`, the request was recomputed, saw a click it
     hadn't handled, and sent it: a late call nobody asked for. (Sodium's
     `gate` drops the event for good.) The fix was to record every
     click as seen.
  2. Recording it changed `request`, and a relation reading `request`
     adds a member whenever it changes: an ignored click became a
     duplicate call. The fix was to make the call read a value that
     changes only with a real request.
  Both are the stale-event problem, now with outgoing I/O: the program
  sends something it shouldn't, and nothing reports it. Of everything
  in this survey, this is the hazard most likely to cause real bugs.
- **Promises**: the observer side is free (an observer runs once the
  value is there, so the book's "early" and "late" tests are the same
  program). The natural model, None until delivered, with lift for
  free from contagious None, doesn't work. With contagious None, None
  can only be tested by `??`: `p if p else ...` is None, and `type(p)`
  is None too. And "once" needs a self-reference, whose first-run value,
  the identity, isn't None, so `p ?? deliver` keeps the identity (and
  prints `<built-in function _identity>`). The test uses an explicit
  sentinel. Contagious None is good at propagating failure, but it makes
  None unusable as an ordinary "absent" value.
- **The map viewer** found two more limits on outgoing events:
  1. A relation gains at most one member per update, so the several
     tiles a scroll needs go out as one batch call. (The batch is a
     value, so Sodium's spark idiom, an event conjured from a constant,
     isn't needed.)
  2. **No I/O at startup.** A relation's definition isn't evaluated on
     the first run, so the tiles visible when the program starts are
     never requested. bin/starserve also takes a lone `M_call`'s
     first-run value as already sent (calls the first run makes aren't
     made again, so that a journal's replay doesn't repeat them). A
     program whose first action is a request needs an input to kick it
     off.
  Fetches can't be cancelled either (the book disposes of unneeded
  promises).
- **Distributed processing** (11.3) is discussion. Its point, that
  transactions and consistency are local and a stream over the network
  is just messages, is what starwasm does: tests/grpc.sh runs three
  programs calling one another over gRPC, each consistent within its
  own updates. No separate test here.
- **Unit testing** (11.4): a whole program is tested exactly as the
  book tests a module, inputs in and outputs compared (every test in
  this directory is one). But since there are no modules, only the pure
  step function can be tested in isolation, as plain Starlark
  (c11_unit_test does both). The reactive wiring is tested only with
  the whole program.

## Chapter 12: Helpers and patterns

| Test | Section | Verdict |
|---|---|---|
| c12_calm | 12.1, calming | direct |
| c12_pause | 12.2, pausing a game clock | direct (was workaround) |
| c12_junction | 12.3, junction / client registry | direct (was workaround) |
| c12_writable_remote | 12.4, writable remote values, lens | direct (was workaround) |
| c12_persistence | 12.5, persistence | direct |
| c12_fridgets | 12.7, an FRP-based GUI system | workaround (was gap) |

- **calm** (12.1) is built in for computed variables (they change only
  if the value differs) and never applies to assigned ones. The book
  explains why Sodium doesn't auto-calm: not every value has equality,
  and comparing large values on every update is expensive. starwasm pays
  that cost always (Starlark values do have equality; functions compare
  by identity). The upside, glitch-free and calm by default, is why
  c06_autocomplete never repeats a lookup. The downside is the
  clearfield problem of chapter 2: a repeated event computed to the same
  value disappears.
- **The pausable clock** (12.2) gives the book's numbers, but it's the
  stale-event pattern again. The pause state is a fold over pause and
  resume that must read the clock (to capture it). So every clock tick
  re-runs it on the last event, and re-running a pause would capture
  the clock again: the fold remembers which events it applied.
- **The junction** (12.3) maps well onto a relation: a member per
  client, keyed by id, which each client updates by sending its member.
  Three limits: clients can't be *created* at run time (no modules);
  there's no delete, so deregistering is a flag; and only an observer
  can read all the members, so the "combined output" can be displayed
  but not used by another definition (the same limit as chapter 3's
  form).
- **Writable remote values** (12.4): the round trip (show `<empty>`,
  send an edit, show the echo) and the lens (three form fields over one
  remote date) work. But the book's point is that a `Value` is a
  composable thing (`map` with a bijection, `lens` with a getter and a
  setter, a `VTextField` built on it), and none of that can be packaged:
  the plumbing is per field. And the write is the c11_lookup hazard: it
  reads the remote value (for the setter), so the echo of the write
  re-runs it on the same edit, which would send it again. It remembers
  the edit it applied.
- **Persistence** (12.5): the book's pattern (state0 in, a lift of all
  the state out, snapshot on save) works directly. But starwasm has a
  different and arguably better answer built in: `--journal=FILE`
  (host/run.mjs and bin/starserve) records every input line and replays
  them at start. That's event sourcing: no State class, no save events,
  and every piece of state comes back, including relations. The cost:
  the journal grows without bound, and a program changed between runs
  replays old inputs into new logic (which is also a feature: a bug fix
  applies to history).
- **Unique IDs** (12.6): Sodium's `Supply` (a referentially transparent
  ID allocator, passed down the tree) isn't needed: struct blocks get an
  implicit `id`, and a relation's new member the next free one (see
  c02_rt_unique_id).
- **Fridgets** (12.7) is the chapter where the book argues that FRP
  composes GUIs better than objects do, and it's the clearest gap of
  modularity. A widget is a function from inputs (size, mouse, keys,
  focus, IDs) to outputs (drawable, desired size, focus requests), and
  forms are built by composing widgets. starwasm can't write a widget
  once and instantiate it, so the form is data plus one fold: the
  object-oriented toolkit's event loop, which Fridgets was written to
  replace. starwasm's actual GUI story is different: bin/starserve
  renders HTML templates from the reactive variables and turns posted
  forms into inputs, so widgets live outside the program.

## Chapter 13: Refactoring

| Test | Section | Verdict |
|---|---|---|
| c13_drag_refactor | 13.2 to 13.5, drag-and-drop: floating element, click vs drag, refactoring | direct (was workaround) |

The features work: the element floats while dragged, and a click with
a small wobble (under 5 pixels) isn't a drag. The refactoring doesn't
carry over. The book's claim is that FRP refactoring is mechanical:
draw circles around groups of statements in the dependency diagram and
make each a module, its incoming arrows constructor arguments, its
outgoing arrows fields (figure 13.8). In starwasm the statements can't
even become separate reactive *definitions*. The document depends on
the drop, the drop on the drag, the drag on the pending phase, and the
pending phase on the document, to find the element pressed. That's a
cycle, which Sodium closes with a `CellLoop`. starwasm can close a
cycle only through one variable's own self-reference, so the whole
cycle must be one fold. The refactoring that remains is into functions
within the fold (`pending`, `dragging`), which is the *traditional*
refactoring of figure 13.7. Only the floating element, which nothing
reads back, can be its own definition.

This generalizes: **any cycle in the dependency graph forces everything
on it into a single fold.** The book's programs are full of cycles (the
spinner, the pump's keypad, the drag, the screens), and Sodium's
`CellLoop`/`StreamLoop` keep them modular. starwasm's rule ("a
definition reads only what's above it") makes cycles impossible to
write by accident, but also impossible to write on purpose, except as a
fold.

## Chapter 14: Adding FRP to existing projects

| Test | Section | Verdict |
|---|---|---|
| c14_immutable_library | 14.2, changing to immutable data structures | direct |
| c14_player | 14.3, streams instead of callbacks: player and controller | direct (was workaround) |

- **Immutability** (14.2): an accum over an immutable library is a
  self-reference returning a new dict. The mutable version the book
  warns against is caught twice: by freezing (an update can't mutate a
  global) and by the type checker (a definition can't mutate what it
  didn't make).
- **Callbacks to streams** (14.3): only the book's "radical way" exists
  here, and it's natural: the controller choosing the next track on
  `ended` is part of the player's fold, so the end of one track and the
  start of the next are one update, with no observable idle moment (the
  book's "conservative way", a thread, can't be written at all). But the
  test found one more stale-event bug: the fold reads `pause`, so
  un-pausing re-ran it on the last tick and added a second that never
  played.
- **Initialization in one transaction** (14.4) is the first run
  (c01_plague2_first). The junction (14.5) is c12_junction. Cells
  replacing mutable variables (14.6) is the whole model.

The book's advice to convert "in small chunks", keeping a bridge
between imperative and FRP parts, has no direct analogue: a starwasm
program is entirely reactive at the top level, and its bridge to other
code is the host's I/O (stdin, HTTP, gRPC). Embedding starwasm logic in
an existing program means running it as a separate process (or Wasm
module) and talking to it through those channels.

## Chapter 15: Future directions

No scenarios to test (the sections are performance, precompiled FRP,
parallelism, syntax improvements, standardization, FRP database
applications, visualization and debugging, visual programming,
refactoring tools). But several of the book's wishes describe starwasm:

- **Auto-lifting** (15.4.1): "It should be possible to write
  `Cell<Integer> c = a.lift(b, (a_, b_) -> a_ + b_)` as `c <- a + b`."
  starwasm's `c : a + b` is exactly that.
- **Implicit forward references** (15.4.2): the book wants
  `count : count + 1`-style accumulators without `CellLoop`. A
  self-reference is that, for a variable's own previous value. General
  forward references between different variables are what starwasm
  doesn't have (chapter 13).
- **FRP database applications** (15.6): "each cell is automatically
  associated with a database key and the values are automatically
  persistent... a web application would be modeled like
  `Stream<Response> application(Stream<Request> sReq)`", with `switch`
  creating cells for each new user. bin/starserve with `--journal` is
  close: relations are keyed collections, the journal makes every
  reactive variable persistent, an update is a transaction, and gRPC's
  `M_request` → `M_response` is that function from requests to
  responses. The per-user state that the book would create with
  `switch` is a member of a relation.
- **Visualization and debugging** (15.7): the REPL (host/repl.mjs and
  the browser REPL) shows each change as it happens (`x = ...` echoes),
  and the type checker reports the types of all reactive variables.

The price of building FRP into the language rather than a library is
the theme of the summary below: a language-level reactive variable is
concise and can't be misused, but it can't be passed around, composed
or created at run time.

## Since then: triggers (`x on t: expr`)

The survey's first finding (stale events: no snapshot, no stream type)
led to a language change: a definition with triggers, `x on t1, t2:
expr` (EXTENSIONS.md, "Triggers"). It is recomputed only when a trigger
fires, and its other reads are snapshots; a trigger that didn't fire
reads as None; and it counts as changed every time it fires, so it is
an event. Ten tests were rewritten with it, and their workarounds (the
remembered id of the last event applied, the "fresh" flags, struct
blocks to keep repeats distinct, tagged merges, sentinel initial
values, and folds that were only safe because they happened to be
idempotent) are gone:

- c02_clearfield, c02_translate, c06_select, c11_lookup, c12_pause and
  c14_player now say it as the book does (direct), with the same
  output.
- c01_plague3_state is direct too, and better than before: with several
  triggers, every event that fired in the update is present
  (`conn on connect, net, ack`), so the "synchronous failure" (connect
  and a failed connection in one input line) is seen. The `??` merge
  kept only the leftmost event and lost it. So triggers also answer gap
  6 below for folds: a combining function is just the step function.
- c04_pump, c10_battle and c12_writable_remote are simpler, with the
  stale-event workarounds gone (the pump's display no longer repeats a
  line on an ignored key), but they stay workarounds for the reasons
  that remain: no modules (c03), no switch for the drag's invalid state
  (c07), no composable Value (c12).

The counts are now **29 direct, 22 workaround, 10 gap**. The rest of
this file describes the survey as it was done, before triggers. The gaps
that triggers don't address are the rest of the list below: components,
switch, time, cycles.

## Since then: components

The second gap (no reusable reactive components) led to another change:
a `def` holding reactive definitions and ending with `return <outputs>`
is a component, instantiated at top level (`s1 : spinner(plus1,
minus1)`), each instance with its own state (EXTENSIONS.md,
"Components"). Instances are expanded at compile time, so the graph is
still static. Five tests were rewritten with it:

- c03_spinner_widget is direct: the spinner is written once and
  instantiated twice, where it was copied with every name renamed.
- c03_form_validation is direct: each email row is a component, so the
  rows are separately reactive (an edit recomputes only its row), where
  the emails were one list set as a whole.
- c04_pump is direct: life_cycle, fill and keypad_preset are components,
  as the book's LifeCycle, Fill, Keypad and Preset modules are classes,
  inputs as parameters and outputs as the return value. One difference
  remains: Keypad and Preset are one component, because they form a
  cycle (the keypad's gate reads the preset, which reads the keypad's
  value), and a component can't loop to another one (no forward
  references).
- c12_writable_remote is direct: each form field is a component (the
  book's VTextField on a lens of the remote value), with its own edits,
  and the fields' writes are merged into the calls (the book's
  StreamJunction). It needed one addition to triggers: in an `on`
  definition, a None written as the whole value is "no event"
  (`... if remote.known else None`), a filter.
- c12_fridgets is a workaround, no longer a gap: the widgets are
  components (a text field, a button), but the layout and the focus are
  still wiring at top level, not composed through a widget tree as
  Fridgets does.

The outputs are the same, except two lines fewer: an observer that
reread an unchanged display in the fridgets and writable remote tests
no longer does. The counts are now **33 direct, 20 workaround, 8 gap**.
c07_zombies can't use components (the number of characters changes at
run time, which static instances can't do), nor can the refactoring
scenarios (c10, c13), whose parts form a cycle and must stay one fold.

## Since then: forward references and time

Two more changes (EXTENSIONS.md, "Triggers" and "Time"):

- **Forward references**: in a definition with triggers, a read of a
  variable defined later is its value from before the update, and not a
  dependency, as Sodium's snapshot of a CellLoop. That closes loops
  without cycles: the pump's Keypad and Preset are separate components
  again (the keypad reads `pr.active`, the preset instance below it); the
  refactoring chapter's DragPending, Dragging, DrawFloating and the
  document are separate definitions (c13, now direct); a deselect reads
  the selection before the click (c02_merge_simultaneous, c05); and the
  order of definitions chooses whether a snapshot sees a value before or
  after the update (c02_snapshot_old_new).
- **Time**: a program with a source `time` and a variable `alarm` has
  its alarms fired at exactly their time, by the runtime, before an
  input that moves time past them; bin/starserve sends real time. The
  book's periodic timer now prints its exact output (c09_periodic), the
  autocomplete debounces itself (c06_autocomplete), each bounce of the
  ball is an event at its exact time (c09_bounce), and a program can
  make its first requests at startup (c11_map_viewer).

Most of the rest was triggers again: a definition with several triggers
sees every event that fired in the update, which is merge with a
combining function (c02_merge_simultaneous and c05, both gaps before);
`x on t` is a stream where a plain definition is a cell
(c08_stream_send_listen, c08_updates_value, c02_redgreen, c02_gamechat,
c06_line_stretch); a definition with a trigger is a promise
(c11_promise); and a component can be unit-tested alone (c11_unit_test).

## Since then: conditional instances

`name while cond: component(args)` (EXTENSIONS.md, "Components") is an
instance that exists only while cond holds: when cond becomes true it
begins with fresh state, and while it's false nothing in it is computed
and it reads as None. That's Sodium's switch over a known set of logic,
the first of the book's two uses of switch (one of a known set active).
The graph is still static: instances are switched on and off, not
created. Four tests were rewritten with it:

- c07_drag_invalid_states is direct (was a gap): the drag logic is a
  component that exists only while a shape is held, so it needs no "am I
  dragging?" check (flatMapLatest's "removing invalid states").
- c07_screens is direct: the game is a component alive while its screen
  or the pause screen shows; Play begins a fresh one, Quit ends it, and
  pausing stops its clock but keeps it.
- c07_tv_remote is direct: each channel is a component alive while
  selected, so a channel not shown costs nothing, and begins afresh when
  selected.
- c01_plague45_threads_leaks is direct: a dialog no longer wanted is a
  conditional instance, and once closed nothing in it is computed (the
  book's "dropping the reference").

## Since then: relations per a source

`a name per source while cond:` + a struct block (EXTENSIONS.md,
"Relations per a source") is a relation with a member per occurrence of
its source, created and removed as the program runs: the second use of
switch, many of a kind. Three pieces, each small:

- **Creation**: a member per change of a lone source (an event), or per
  member of a source relation (same id). Only the source creates.
- **Per-member logic**: fields may have their own triggers
  (`pos on spawn, tick: spawn ?? step(...)`), computed member by member,
  and the relation's name in the block is the member itself. The source
  fires only for the member it creates, so an existing member never
  takes a later event's value.
- **Destruction**: `while cond` removes the members it is false of, and
  the members of relations per them go too (a cascade by id).

And one change to reading relations: iterated over (`for m in x`,
`len(x)`), a relation is its list of members in a definition too, not
only in an observer. So an aggregate is a definition, and a member can
read all the others, as they were before the update (Sodium's snapshot
of the scene: every zombie moves on the same picture).

Three tests change:

- c07_zombies is direct: each character is a member of
  `a char per arrival while not char.fell:`, the four starting ones and
  the portal's arrivals alike, with its own body and kind fields; a bite
  is a change of kind, which picks the logic; a zombie in a hole is
  removed. The switch is data (the kind field), not a replaced graph,
  but the logic is per character again, which is what the chapter is
  about. (The output differs from before: each human now has its own
  random generator.)
- c12_junction is direct: a client per registration, updated by notify
  events for its id, removed on leave (no more "active" flag), and the
  notification area is a definition over all the clients.
- c10_battle is direct: the drag is a conditional instance, as in
  c07_drag_invalid_states, so "not dragging" is no longer a state; the
  release commits what was shown before it (a forward reference), lock
  included, so the drag no longer reads shift and nothing depends on
  its step being idempotent. Same output.

What it costs: every existing member is recomputed when anything its
block reads changes (a field recomputes only if what it reads changed,
but each member is visited), as a fold over the list would be; Sodium's
per-character graph only recomputes what a change reaches. And members
are data in one relation, not separate graphs: a member can't hold a
relation of its own.

## Since then: never is not applicable

c02_never_constant was a gap: there is no stream that can't fire. On
reflection it doesn't apply. Sodium needs never to fill a stream
argument that a use has nothing for (STextField(init) passes it as the
stream that sets the text). In starwasm, what a use has nothing for is
left out: a merge with never would be the other operand, and a constant
is a plain global. The one place a reactive variable is required, a
component's parameter used as a trigger, is rare, and a source that
nothing sends to fills it. (A built-in `never` was tried and dropped:
it added a name for that one case.)

## Since then: several sends to one input are an error

c08_multi_send was a gap: two sends to one input in a transaction keep
the last, and a source can't be given a combining function. It doesn't
apply either. A transaction is one input line, and what it is for is
several *different* inputs at once (an event with its time, a form's
fields, several members of a relation); one input given twice on a line
has no use, so it is now refused ("s is given a value twice on this
line"), as a field given twice in `struct(...)` is. Sends to one input
can't coincide, so there is nothing to combine: the host, which composes
the line, combines its values first. (A transaction still can't span
lines, which Sodium's Transaction.run allows; nothing in the survey needs
it.)

## Since then: splits

`name : *list` (EXTENSIONS.md, "Splits") makes each element of a list an
event of name in an update of its own, right after the update that made
the list, as Sodium's split puts each in a transaction of its own. So
c08_split is direct: `n : *packet` and a plain accumulator,
`total on n: total + n`, print 100, 115, 175, 176, 181, one update each.

The choice was between the runtime replaying the list (this) and each
consumer expanding it (a fold looping over a list, `per` making several
members of one event). Replaying composes: everything downstream deals
in single events, so a fold, a trigger, `a zombie per n` or a component
written for one event works on a batch unchanged; expanding would leak
the list into every reader. What it costs is atomicity: the items are
separate updates, so observers see each, and if one fails the earlier
ones stay applied (as in Sodium). It can't loop: an item updates only
what is defined after the split, and a split reads only what is defined
before it.

## Where it stands

61 scenarios: **56 direct, 3 workaround, 0 gap, 2 not applicable** (the
survey began at 22 direct, 29 workaround and 10 gap).

There are no gaps left.

The workarounds, and what's missing in each:

- **Composition beyond components**: c12_fridgets (widgets are
  components, but layout and focus are wiring, not composed through a
  widget tree).
- **I/O granularity** (c11_map_viewer): a relation gains one member per
  update, so several requests go out as one batch call, and a call can't
  be cancelled.
- **Sequence** (c08_defer): a protocol's send and retry are one fold
  (sequential code in a step function), not separate definitions.

What remains are three workarounds, about structure (a widget tree),
I/O and sequence rather than missing primitives. Components per member
of a relation (`a zombie per spawn: new_zombie(...)`) would make
per-member logic reusable, but no scenario needs it.

## Summary: gaps and tradeoffs (as surveyed, before the changes above)

61 scenarios: **22 direct, 29 workaround, 10 gap** (before triggers;
see above). The gaps:
c02_merge_simultaneous, c02_never_constant, c03_spinner_widget,
c05_compositionality, c06_autocomplete, c07_drag_invalid_states,
c08_multi_send, c08_split, c09_periodic, c12_fridgets.

### Where starwasm matches or beats the book

- **Lift, map on cells, accumulators, filters, unique IDs** are ordinary
  expressions: `total : a + b`, `value : value + d`,
  `down : m if ... else down`. This is the book's own wish for syntax
  (15.4: auto-lifting, implicit forward references for accumulators).
- **Glitch freedom and transactions**: one input line is one atomic
  update, recomputed in topological order, with observers run after. No
  RxJS-style glitches (c06_glitch), no cursor flicker (c01_plague1).
- **The six plagues** are banished as in Sodium, several of them
  statically: no listener registration (so no leaks, no missed first
  event), no `send` from inside the graph, cycles rejected at compile
  time, functions can't read reactive state, and mutation is caught by
  freezing and the type checker. Sodium enforces most of these at run
  time or by convention.
- **Atomic multi-step updates**: the player's next track (c14) and the
  protocol retry (c08_defer) happen inside one update, so states the
  book worries about (an idle moment between tracks, a deferred retry)
  can't be observed.
- **Keyed routing** (c08_addressing): relations route an event to the
  member with its key, which the book calls a scalability problem
  needing a custom primitive.
- **Persistence and I/O**: the journal is event-sourced persistence with
  no code (c12_persistence), and bin/starserve's gRPC relations are the
  book's "I/O action" shape, with failures as values (c11_lookup).
- **calm** is built into computed variables (c12_calm).

### The gaps, by how much they matter

1. **Stale events (the most important finding).** There are no
   streams. An event is a lone variable that keeps its last value, so
   a definition that reads an event *and* some state is recomputed
   when the state changes, re-applying the old event. It came up in
   almost every chapter:
   - the connector (c01_plague3);
   - translate (c02_translate);
   - the pump's keypad (c04_pump);
   - the select alert (c06_select);
   - Shift in drag-and-drop (c10_battle);
   - the dictionary lookup (c11_lookup);
   - the pausable clock (c12_pause);
   - the writable remote (c12_writable_remote);
   - the player (c14_player);
   - and the gRPC duplicate call fixed earlier (tests/grpc_refire.sh).

   The workaround is always the same: remember the `id` of the last
   event applied and ignore it when seen again. It's easy to forget, and
   forgetting is silent: the program sends a request twice, sends a late
   one, adds a second that never played, or re-captures a clock. The
   underlying missing feature is Sodium's **snapshot**: a read that
   doesn't trigger recomputation. A starwasm-shaped fix could be either:
   - a way to mark a read as non-triggering (`sample(x)`, allowed only
     in definitions); or
   - first-class event variables that are "present" only in the update
     where they fire. The earlier design discussion (lone variables as
     events, in a merge) is a step in that direction: `a ?? b` already
     reads only the operands that changed in the update.

   Either would make most of the workarounds above unnecessary.
2. **No reusable reactive components.** Reactive variables live only at
   the main file's top level; functions can't refer to them, and loaded
   modules can't define them. So nothing reactive can be packaged and
   instantiated: the spinner widget (c03), the pump's modules (c04), the
   game characters (c07), the `Value` type (c12_writable_remote) and the
   whole Fridgets toolkit (c12_fridgets). Programs end up as one flat set
   of definitions plus pure step functions, which is the state-machine
   style FRP set out to replace. Something like parameterized reactive
   modules, instantiated at top level with named inputs and outputs,
   would close most of this without needing `switch`.
3. **No dynamic graph** (`switch`, `sample` in construction): logic can't
   be created on an event or removed. Dynamic collections become lists
   in a fold (c07_zombies), "invalid states" stay representable
   (c07_drag_invalid_states), and inactive logic is always computed
   (c07_tv_remote, c07_screens). Relations are the nearest thing (a
   keyed collection with a definition per member), but a lone definition
   can read only a relation's current member, never all members (only
   observers can), so aggregates over a collection are out of reach
   (c03_form_validation, c12_junction).
4. **No time.** There's no clock and no way to ask for an alarm, so
   `debounce`, periodic timers, timeouts and animations depend on the
   host sending ticks, and every timed reaction is late by up to one
   input (c06_autocomplete, c09_periodic, c09_bounce). A program could
   output its next wake-up time (as it outputs `M_call`), and the host
   could send a tick then.
5. **Cycles force folds.** Without forward references, a cycle can only
   go through one variable's self-reference, so everything on the cycle
   becomes one fold (the keypad and preset in c04, the drag in c10 and
   c13), and the book's "refactor by drawing circles" (chapter 13)
   doesn't apply.
6. **Merge drops simultaneous events.** `a ?? b` is Sodium's `orElse`;
   there's no `merge(s, f)` to combine simultaneous events (c02, c05,
   c01_plague3), no combining function for two sends to the same input
   in one transaction (c08_multi_send), and no `split` (c08_split).
7. **Maps of events lose repeats.** A computed variable changes only
   when its value differs, so mapping events to a constant makes them
   disappear (c02_clearfield, c08_stream_send_listen). Mapping to a
   struct block (whose implicit `id` differs) is the rule to remember.
8. **No `never`, no Optional.** Every source is settable by input
   (c02_never_constant), and with contagious None, None can only be
   tested with `??`, so it can't serve as "absent" (c11_promise,
   c04_lifecycle).
9. **No I/O at startup.** A relation isn't evaluated on the first run,
   and bin/starserve treats first-run calls as already made, so a
   program can't make a request until some input arrives
   (c11_map_viewer).

### Pitfalls in starwasm itself, found along the way

These aren't design gaps but diagnostics that would have saved time:

- **Silent rollback.** An update that produces a None where it's not
  allowed is rolled back as a whole, and recorded only in the variable's
  `xError` relation. Nothing goes to stderr. Three tests (the leaks
  test's `closed : True`, the pump's sale, and addressing) appeared to
  ignore their input, or do nothing at all, until the error relations
  were inspected. (Since fixed: when nothing reads `xError`, a rejected
  update is now also reported on stderr, "update not applied: sale would
  be None ...": EXTENSIONS.md, under relations' "Errors".)
- **The identity in a field silently unsets a variable.** On the first
  run, a self-reference is the identity. If a struct field holds it, the
  variable is quietly unset and nothing reading it runs (c02_translate,
  c02_rt_split). With `--nocontagiousnone` the same program prints
  `<built-in function _identity>`. (Since fixed: the end of the first run
  now reports each variable left unset this way, "latin is unset:
  latin.text would be None: it reads its own previous value...": see
  EXTENSIONS.md, "Atomic updates".)
- **Partial updates and output flags.** A field reading only the trigger
  keeps its old value when another dependency changes, so a "fresh"
  flag must read everything the block reads (c06_select).
- **Contagious None and familiar idioms**: `x or default` stays None,
  `x == None` doesn't compile, `type(None)` is None. `??` is the only
  test.
- **Shadowing a builtin** with a reactive variable turns its uses into
  self-references (`reversed : ...reversed(...)`, c02_label_reverse).
- `%` doesn't support `%.2f` (c04_pump formats money by hand).

### The tradeoff in one sentence

Sodium is a library: its streams and cells are values you can pass,
compose, store and create at run time, at the price of verbose syntax,
explicit loops and run-time enforcement. starwasm puts FRP in the
language: reactive variables are concise, glitch-free, statically
checked and impossible to misuse in the ways the plagues describe, but
they're fixed, named, top-level things, without a stream type. Most of
this survey's workarounds trace back to those two facts: no streams
(stale events, lost repeats, no snapshot) and nothing first-class to
compose (no modules, no switch, cycles as folds).
