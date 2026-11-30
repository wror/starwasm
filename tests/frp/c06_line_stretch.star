# frp: 6.2.4 workaround
# line-stretch (listing 6.3): on mouse-up, draw a line from the latest
# mouse-down position, and a cross at every down and up. RxJS:
# sMouseUp.withLatestFrom(sMouseDown, ...), which, unlike Sodium's
# snapshot of sMouseDown.hold(null), outputs nothing if there has been
# no mouse-down yet.
#
# The crosses are a merge of down and up. The line is a snapshot: it
# must be drawn on mouse-up only, not when the next mouse-down moves the
# start. Reading both makes it depend on both, so this uses the
# c02_translate pattern: draw only when up's id differs from the one last
# drawn. (A down that hasn't happened, id 1, gives no line, as with
# withLatestFrom.) And as a down recomputes the block (with a new
# implicit id, so it counts as changed), the observer draws only when
# the block says it's fresh: an output event needs its own "this
# update" flag.
down:
    x: 0
    y: 0
up:
    x: 0
    y: 0
cross : down ?? up
print("cross at (%d,%d)" % (cross.x, cross.y)) if cross.id > 1 else None

line:
    drawn: up.id
    fresh: up.id != line.drawn and down.id > 1
    seg: (down.x, down.y, up.x, up.y) if up.id != line.drawn and down.id > 1 else (line.seg if line.seg else ())
print("line", line.seg) if line.fresh else None
