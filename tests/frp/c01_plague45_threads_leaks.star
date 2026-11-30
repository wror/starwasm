# frp: B.5 workaround
# Plagues 4 and 5, threading issues and leaking callbacks (appendix B.4,
# B.5). Threads: a starwasm program is single-threaded, and every update
# (an input line; for bin/starserve, a form, a gRPC request or reply) is
# applied one at a time, as a whole; there is no addListener or
# removeListener, so no callback can come after one (plague 4 can't
# happen: direct).
#
# Leaks: Sodium keeps a listener alive only while what it listens to is
# referenced, and dropping the reference (or the unlisten() returned by
# listen) ends it. Here nothing is registered, so nothing leaks, but
# nothing can be dropped either: the graph is fixed when the program is
# compiled. A part of the program that should stop (a dialog closed)
# has to be guarded by state, and it is still evaluated on every change
# of what it reads.
closed : False
price : 10
# the dialog's view of the price, wanted only until it is closed; computed
# counts its recomputations (a field reading only the block itself is
# recomputed whenever the block is)
dialog:
    text: (None if closed else "price: %d" % price) ?? None
    computed: dialog.computed + 1
print(dialog.text ?? "(closed)", "- computed", dialog.computed, "times")
