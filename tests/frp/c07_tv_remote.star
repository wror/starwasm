# frp: 7.2 workaround
# switch, the TV remote (7.2.1, figure 7.1): three channels (fuzz, one,
# two), each a Cell<Image>; buttons select one; the screen shows the
# selected channel. Sodium: selected = sButton1.map(u -> one)
# .orElse(sButton2.map(u -> two)).hold(fuzz), a Cell<Cell<Image>>, and
# screen = Cell.switchC(selected).
#
# There are no cells of cells: a reactive variable holds a value, never
# another reactive variable. When the channels are known in advance, the
# screen can index them by the selection, and the value is right. What
# differs is that the screen reads every channel, so it's recomputed
# whenever any channel changes (twice below for a channel not shown),
# and every channel is always computed: switch's "only the selected
# logic runs" (7.2) can't be had.
fuzz : "fuzz"
one : "news, frame 0"
two : "cartoon, frame 0"
button:                       # 0 fuzz (default), 1 or 2
    channel: 0
screen:
    image: [fuzz, one, two][button.channel]
    computed: screen.computed + 1     # counts recomputations
print("screen:", screen.image, "| computed", screen.computed, "times")
