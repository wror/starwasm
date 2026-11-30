# frp: 7.5 workaround
# Zombies (7.3 to 7.5): humans walk in a random direction and change it
# when bored (after 1 to 3 ticks, here) or about to walk into a hole;
# zombies walk toward the nearest human, at half speed, and bite one
# they reach, which turns it into a zombie (7.4, switch); a new human
# comes in through the portal every 6 ticks, and a zombie that walks
# into a hole is destroyed (7.5, creation and destruction).
#
# Sodium gives each character its own FRP logic (a module with a
# CellLoop of its trajectory, sampled time and the scene), turns a human
# into a zombie by switching its logic (switchC and switchS of a hold of
# the logic), and adds and removes characters by accumulating a State of
# maps from id to cells and streams, merged and sequenced again on every
# change (7.6 discusses the cost).
#
# starwasm can't build or replace logic as it runs: the graph is fixed
# when the program compiles. So the characters are data (a list of
# structs) and the game is one fold over the tick events: a bite
# changes a character's kind, creation and destruction are list
# operations. That's the classic game loop the book contrasts FRP with;
# it is simple and works, but the per-character encapsulation (the
# chapter's point) is gone: all character logic is in one step function.
# The world is on a grid, with integer steps, and "random" is a seeded
# generator in the state, so runs are reproducible.
W = 12
H = 8
PORTAL = (6, 4)
HOLES = [(2, 2), (9, 5)]
DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1)]

tick:
    n: 0

def rand(seed):
    seed = (seed * 1103515245 + 12345) % 2147483648
    return seed, seed // 65536

def clamp(v, lo, hi):
    return lo if v < lo else hi if v > hi else v

def sign(v):
    return 1 if v > 0 else -1 if v < 0 else 0

def human(c, t, seed):
    x, y = c.x + c.dx, c.y + c.dy
    if t - c.t0 >= c.period or (x, y) in HOLES or x < 0 or x >= W or y < 0 or y >= H:
        seed, r = rand(seed)
        d = DIRS[r % 4]
        seed, r = rand(seed)
        c = struct(id = c.id, kind = "human", x = c.x, y = c.y, dx = d[0], dy = d[1], t0 = t, period = 1 + r % 3)
        x, y = c.x + c.dx, c.y + c.dy
        if (x, y) in HOLES:
            x, y = c.x, c.y
    return struct(id = c.id, kind = "human", x = clamp(x, 0, W - 1), y = clamp(y, 0, H - 1), dx = c.dx, dy = c.dy, t0 = c.t0, period = c.period), seed

def zombie(c, t, humans):
    if t % 2 or not humans:
        return c              # half speed
    near = sorted([(abs(h.x - c.x) + abs(h.y - c.y), h.id, h) for h in humans])[0][2]
    return struct(id = c.id, kind = "zombie", x = c.x + sign(near.x - c.x), y = c.y + sign(near.y - c.y), dx = 0, dy = 0, t0 = 0, period = 0)

def step(w, t):
    seed = w.seed
    moved = []
    humans = [c for c in w.chars if c.kind == "human"]
    for c in w.chars:
        if c.kind == "human":
            c, seed = human(c, t, seed)
        else:
            c = zombie(c, t, humans)
        moved.append(c)
    # bites: a human on a zombie's square becomes a zombie (7.4)
    zs = [(c.x, c.y) for c in moved if c.kind == "zombie"]
    bitten = [c.id for c in moved if c.kind == "human" and (c.x, c.y) in zs]
    chars = [struct(id = c.id, kind = "zombie", x = c.x, y = c.y, dx = 0, dy = 0, t0 = 0, period = 0) if c.id in bitten else c for c in moved]
    # destruction: zombies in holes (7.5)
    fallen = [c.id for c in chars if c.kind == "zombie" and (c.x, c.y) in HOLES]
    chars = [c for c in chars if c.id not in fallen]
    # creation: a human through the portal every 6 ticks (7.5)
    next_id = w.next_id
    if t > 0 and t % 6 == 0:
        chars.append(struct(id = next_id, kind = "human", x = PORTAL[0], y = PORTAL[1], dx = 1, dy = 0, t0 = t, period = 2))
        next_id += 1
    return struct(t = t, seed = seed, next_id = next_id, chars = chars, bitten = bitten, fallen = fallen)

START = struct(t = 0, seed = 7, next_id = 5, bitten = [], fallen = [], chars = [
    struct(id = 1, kind = "human", x = 3, y = 3, dx = 1, dy = 0, t0 = 0, period = 2),
    struct(id = 2, kind = "human", x = 8, y = 2, dx = 0, dy = 1, t0 = 0, period = 3),
    struct(id = 3, kind = "zombie", x = 10, y = 6, dx = 0, dy = 0, t0 = 0, period = 0),
    struct(id = 4, kind = "zombie", x = 0, y = 7, dx = 0, dy = 0, t0 = 0, period = 0),
])

world : step(world if world else START, tick.n) if tick.n > 0 else START

def show(w):
    hs = len([c for c in w.chars if c.kind == "human"])
    zs = len([c for c in w.chars if c.kind == "zombie"])
    ev = (" bitten %s" % w.bitten if w.bitten else "") + (" fell %s" % w.fallen if w.fallen else "")
    return "t=%d humans %d zombies %d%s" % (w.t, hs, zs, ev)

print(show(world))
