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

## Chapter 6: FRP on the web (RxJS, Kefir.js, Flapjax)

| Test | Section | Verdict |
|---|---|---|
| c06_connect_dots | 6.2.3, scan | direct |
| c06_line_stretch | 6.2.4, withLatestFrom | workaround |
| c06_select | 6.3, BehaviorSubject (and Kefir, Flapjax) | workaround |
| c06_glitch | 6.4.1, glitches in combineLatest | direct |
| c06_autocomplete | 6.6, autocomplete | gap (debounce needs time) |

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
| c07_tv_remote | 7.2, switch: the TV remote | workaround |
| c07_zombies | 7.3 to 7.5, zombies: characters, a bite, creation and destruction | workaround |
| c07_drag_invalid_states | 7.8, removing invalid states (flatMapLatest) | gap |
| c07_screens | 7.9, switching between screens | workaround |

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
| c08_stream_send_listen | 8.1.1, send and listen on a stream | workaround |
| c08_multi_send | 8.1.2, several sends in one transaction | gap |
| c08_cell_send_listen | 8.1.3, send and listen on a cell | direct |
| c08_updates_value | 8.4, updates and value | workaround |
| c08_split | 8.5, split | gap |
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
| c09_fwoomph_cross | 9.2, position as a function of time | workaround |
| c09_periodic | 9.4, measuring time: a periodic timer | gap |
| c09_bounce | 9.4.3, the bouncing ball | workaround |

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
