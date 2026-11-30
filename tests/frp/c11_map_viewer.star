# frp: 11.2.1 workaround
# The map viewer (11.2.1, listing 11.8, and the spark idiom of 11.2.2):
# drag the map; work out which tiles the window needs; start a fetch
# (a promise) for each tile not already fetched, dispose of those no
# longer needed; draw the scene, redrawing as tiles arrive. RxJS keeps a
# list of tile promises (instantiated in withLatestFrom, which the book
# admits breaks referential transparency), and flatMapLatest for the
# scene; Sodium's version starts each fetch with a "spark"
# (Operational.value of a constant cell) inside a snapshot.
#
# Fetches are outgoing calls (a relation, Tiles_call, as bin/starserve
# makes for gRPC) and arrivals incoming members (Tiles_reply, here from
# standard input). Two differences:
#   - a relation gains one member per update, so the tiles a scroll
#     newly needs go out as one batch call, not one call per tile (no
#     spark is needed: the batch is a value);
#   - fetches can't be disposed: a call made is made, and a tile that
#     arrives after scrolling away is just kept;
#   - startup: a relation's definition isn't evaluated on the first run,
#     so no call can be made then. The program asks to be woken at once
#     (an alarm, EXTENSIONS.md "Time"), and makes its first batch then:
#     bin/starserve fires it in real time; here the input moves time.
#     (Before time, the tiles needed at startup were never fetched: see
#     ANALYSIS.md.)
TILE = 100
COLS = 4
ROWS = 3
WIN_W = 150
WIN_H = 100
scroll:                       # the scroll origin, from dragging
    x: 0
    y: 0

def needed_tiles(x, y):
    out = []
    for c in range(x // TILE, (x + WIN_W) // TILE + 1):
        for r in range(y // TILE, (y + WIN_H) // TILE + 1):
            if c >= 0 and c < COLS and r >= 0 and r < ROWS:
                out.append(r * COLS + c)
    return out

needed : needed_tiles(scroll.x, scroll.y)

fetch:                        # requested so far, and what this scroll adds
    have: sorted(set(fetch.have + needed))
    new: [t for t in needed if t not in fetch.have]
time : 0
alarm : 1                     # wake at once: the first batch
started on time: True
batch : (fetch.new if fetch.new else (batch if batch else [])) if started ?? False else []
a Tiles_call:
    tiles: batch
print("fetch", Tiles_call[-1].tiles) if Tiles_call else None

a Tiles_reply:                # a tile arrived
    tile: 0
    image: ""

def put(d, k, v):
    d = dict(d)
    if k >= 0:
        d[k] = v
    return d

images : put(images if images else {}, Tiles_reply.tile ?? -1, Tiles_reply.image ?? "")
scene : [(t, images.get(t, "...")) for t in needed]
print("scene:", scene)
