# Conditional instances: `name : component(args) while cond` is an
# instance that exists only while cond holds. When cond becomes true it
# begins with fresh state (its definitions computed anew, its triggers
# unfired); while cond is false nothing in it is computed, and it reads
# as None. Here the drag logic exists only while the button is down
# (flatMapLatest's "removing invalid states"), counting the moves of
# each drag from 0. Input: reactive_while.in.
mouse:
    kind: "none"
    x: 0
    y: 0
pressed on mouse: (mouse.kind == "down") if mouse.kind in ("down", "up") else None
down_at on mouse: (mouse.x, mouse.y) if mouse.kind == "down" else None

def dragging(mouse, x0, y0):
    moves on mouse: (moves if moves else 0) + 1 if mouse.kind == "move" else None
    pos : ((mouse.x - x0, mouse.y - y0) if mouse.kind == "move" else (0, 0))
    return struct(moves = moves ?? 0, by = pos)

d : dragging(mouse, down_at[0], down_at[1]) while pressed ?? False
print("drag:", d ?? "(not dragging)")
