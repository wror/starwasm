# frp: B.5 direct
# Plagues 4 and 5, threading issues and leaking callbacks (appendix B.4,
# B.5). Threads: a starwasm program is single-threaded, and every update
# (an input line; for bin/starserve, a form, a gRPC request or reply) is
# applied one at a time, as a whole; there is no addListener or
# removeListener, so no callback can come after one (plague 4 can't
# happen: direct).
#
# Leaks: Sodium keeps a listener alive only while what it listens to is
# referenced, and dropping the reference (or the unlisten() returned by
# listen) ends it. Here nothing is registered, so nothing leaks; and a
# part of the program that should stop (a dialog closed) is a component
# instantiated while it is wanted (`dialog while not closed:
# view(price)`): closed, it ends, and nothing in it is computed any more (its
# count of recomputations stops). Before conditional instances, it was
# guarded by state and still recomputed on every change of what it read
# (see ANALYSIS.md).
closed : False
price : 10

def view(price):
    """The dialog's view of the price, counting its recomputations."""
    text : "price: %d" % price
    computed on price: (computed if computed else 0) + 1
    return struct(text = text, computed = computed ?? 0)

dialog while not closed: view(price)
print(dialog.text if dialog ?? False else "(closed)", "- computed", str(dialog.computed) if dialog ?? False else "no more", "times")
