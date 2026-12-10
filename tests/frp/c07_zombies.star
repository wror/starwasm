# frp: 7.5 direct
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
# Here each character is a member of a relation triggered by arrivals
# (`a char on arrival:`): one is created per arrival (the four at the start,
# given on standard input, and the portal's), each has its own fields,
# computed member by member on every tick (a component's `return on
# tick:` block: the arrival sets them, a tick steps them), and one is
# destroyed when its field del
# is True (a zombie in a hole). A character reads the others as
# `[c for c in char]`: all of them, as they were before the tick (Sodium's
# snapshot of the scene). A bite is a change of the kind field, which picks
# the logic: the switch is data, not a replaced graph, but the logic is
# still per character. The world is on a grid, with integer steps, and
# "random" is a seeded generator per character, so runs are reproducible.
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

def walk(b, t):
    """A human's next body: on, or (bored, or at a hole or wall) a new
    direction and period."""
    x, y = b.x + b.dx, b.y + b.dy
    if t - b.t0 >= b.period or (x, y) in HOLES or x < 0 or x >= W or y < 0 or y >= H:
        seed, r = rand(b.seed)
        d = DIRS[r % 4]
        seed, r = rand(seed)
        b = struct(x = b.x, y = b.y, dx = d[0], dy = d[1], t0 = t, period = 1 + r % 3, seed = seed)
        x, y = b.x + b.dx, b.y + b.dy
        if (x, y) in HOLES:
            x, y = b.x, b.y
    return struct(x = clamp(x, 0, W - 1), y = clamp(y, 0, H - 1), dx = b.dx, dy = b.dy, t0 = b.t0, period = b.period, seed = b.seed)

def chase(b, t, chars):
    """A zombie's next body: a step toward the nearest human, every other
    tick."""
    humans = [c.body for c in chars if c.kind == "human"]
    if (t % 2) or not humans:
        return b              # half speed
    near = humans[0]
    for h in humans:
        if abs(h.x - b.x) + abs(h.y - b.y) < abs(near.x - b.x) + abs(near.y - b.y):
            near = h
    dx, dy = near.x - b.x, near.y - b.y
    return struct(x = b.x + (1 if dx > 0 else -1 if dx < 0 else 0), y = b.y + (1 if dy > 0 else -1 if dy < 0 else 0),
                  dx = 0, dy = 0, t0 = 0, period = 0, seed = b.seed)

def turn(c, chars):
    """A character's kind: a human a zombie stands on is bitten (7.4)."""
    zs = [(z.body.x, z.body.y) for z in chars if z.kind == "zombie"]
    return "zombie" if c.kind == "zombie" or (c.body.x, c.body.y) in zs else "human"

start:                        # standard input: a character comes in
    kind: "human"
    body:
        x: 0
        y: 0
        dx: 1
        dy: 0
        t0: 0
        period: 2
        seed: 1
portal on tick: struct(kind = "human", body = struct(x = PORTAL[0], y = PORTAL[1], dx = 1, dy = 0, t0 = tick.n, period = 2, seed = tick.n)) if tick.n % 6 == 0 else None
arrival : start ?? portal

# (a component: its `return on tick:` definitions are computed when the
# character arrives and on each tick; arrival, char's trigger, reads as
# None in a character it didn't make; tick.n ?? 0: either may not have
# fired, as far as the type checker knows; when arrival didn't, tick did;
# char is the character itself, as it was: char.body is where it was)
def character(tick):
    return on tick:
        kind: arrival.kind ?? turn(char, [c for c in char])
        body: arrival.body ?? (chase(char.body, tick.n ?? 0, [c for c in char]) if kind == "zombie" else walk(char.body, tick.n ?? 0))
        del: kind == "zombie" and (body.x, body.y) in HOLES   # (7.5: destroyed)

a char on arrival: character(tick)

def show(t, chars):
    hs = [c.id for c in chars if c.kind == "human"]
    zs = [c.id for c in chars if c.kind == "zombie"]
    return "t=%d humans %s zombies %s" % (t, hs, zs)

print(show(tick.n, char))
