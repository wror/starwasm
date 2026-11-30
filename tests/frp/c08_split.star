# frp: 8.5 gap
# split (listing 8.6): packets of numbers, each number processed in a
# transaction of its own, accumulated: sending [100, 15, 60] then [1, 5]
# prints 100, 115, 175, 176, 181.
#
# starwasm can't make transactions: one input line is one update. The
# accumulator can fold over the packet inside its update, and keep the
# running totals as a list, but the observer sees one update per packet
# (the intermediate totals are in a list, not separate events), and
# logic downstream must deal in lists, the clunkiness split avoids.
packet : []
acc : struct(total = (acc.total if acc else 0) + sum_(packet), steps = running((acc.total if acc else 0), packet))

def sum_(xs):
    n = 0
    for x in xs:
        n += x
    return n

def running(start, xs):
    out = []
    for x in xs:
        start += x
        out.append(start)
    return out

print("totals:", acc.steps) if acc.steps else None
