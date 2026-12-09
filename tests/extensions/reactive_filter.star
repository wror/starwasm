# A filter: `value if cond` without else, as the whole value of a reactive
# definition or a struct block's field. In a definition (or field) with
# triggers it is "no event" when cond is false (it keeps its value, or
# stays unfired); in a plain one, it keeps its previous value. Elsewhere
# (inside an expression, in a function) a conditional needs its else.
n : 0
value : n if n >= 0
big on n: n if n > 10
a log on n:
    v: n
    pos on n: n if n > 0
print("value", value, "big", big ?? "-", "log", [(e.v, e.pos) for e in log])
