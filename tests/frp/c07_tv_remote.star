# frp: 7.2 direct
# switch, the TV remote (7.2.1, figure 7.1): three channels (fuzz, one,
# two), each a Cell<Image>; buttons select one; the screen shows the
# selected channel. Sodium: selected = sButton1.map(u -> one)
# .orElse(sButton2.map(u -> two)).hold(fuzz), a Cell<Cell<Image>>, and
# screen = Cell.switchC(selected).
#
# Each channel is a component (a decoder of its feed, counting the
# frames it decodes), instantiated while it is selected (`ch1 while
# button.channel == 1: channel(one)`): only the selected channel's
# logic exists and runs, as with switchC, so the frames of a channel not
# shown cost nothing (below, two's frames while one is shown aren't
# decoded), and a channel begins afresh when selected. The screen shows
# the live one, or fuzz. Before conditional instances, every channel was
# always computed, and the screen recomputed for any of them (see
# ANALYSIS.md).
fuzz : "fuzz"
one : "news, frame 0"
two : "cartoon, frame 0"
button:                       # 0 fuzz (default), 1 or 2
    channel: 0

def channel(feed):
    """A channel's decoder: the image, and how many frames it decoded."""
    decoded on feed: (decoded if decoded else 0) + 1
    return struct(image = feed, frames = decoded ?? 0)

ch1 while button.channel == 1: channel(one)
ch2 while button.channel == 2: channel(two)
screen : (ch1.image if ch1 ?? False else ch2.image if ch2 ?? False else fuzz)
frames : [str(ch1.frames) if ch1 ?? False else "-", str(ch2.frames) if ch2 ?? False else "-"]
print("screen:", screen, "| frames decoded by channel 1, 2:", frames)
