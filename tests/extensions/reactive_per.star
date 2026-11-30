# Relations per a source: `a name per source [while cond]:` (EXTENSIONS.md,
# "Relations per a source"). A zombie per spawn (an event), moved on each
# tick toward the human, avoiding the others, and removed once it falls in
# a hole; a scene entry per zombie (a relation: same id, removed with it).
HOLES = [5]

def step(p, human, others):
    d = 1 if human > p else -1 if human < p else 0
    if p + d in others:
        return p
    return p + d

human : 10
spawn : 0     # an event: a new zombie here
tick : 0      # an event: everyone moves

a zombie per spawn while not zombie.fallen:
    pos on spawn, tick: spawn ?? step(zombie.pos, human, [z.pos for z in zombie])
    fallen: zombie.pos in HOLES
    moves on tick: (zombie.moves ?? 0) + 1

a scene per zombie:
    label: "z" + str(zombie.id) + "@" + str(zombie.pos)

count : len(zombie)

print("zombies", [(z.id, z.pos, z.moves) for z in zombie])
print("scene", [s.label for s in scene])
print("count", count)
