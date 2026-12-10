# A reactive variable's value (a relation's member too) can't hold a
# function: it has no literal form, so it couldn't be kept in a snapshot.
# An update that would put one there fails, as one that would leave an
# unhandled None does: it isn't applied, the reason is on stderr, and the
# variable's relation of errors gets a member (the type checker rejects
# this program: typecheck/unify.star, data_pred).
def double(x):
    return x * 2

OPS = {"double": double, "halve": lambda x: x // 2, "len": len, "upper": "x".upper}

n : 1
pick : "none"
f : OPS.get(pick, n)                    # a function once pick names one
an item:
    k: req.k
    op: [OPS.get(req.k, req.k)]         # a member with a function in a list
print("f", f, "item", [i.k for i in item])
print("fError", [(e.trigger, e.field, provenance(e.value)) for e in fError])

# option:nocheck (it has type errors: this tests what the program does at run time)
