# In a lone struct block, a field reading another field of the block (by
# name, or as x.f) reads it as computed so far in this computation: the
# fields before it are as just computed, the others (itself, those after
# it) as they were. And partial updates recompute a field when a field
# before it that it reads changed, as for a relation's member.

request : struct(id = "", qty = 0)
report : struct(id = "")

state:
    pending: request.id
    acked: (pending == report.id) ?? False
    # reads acked as just computed (not as it was)
    qty: request.qty if acked else 0
    # reads a field after it: as it was
    early: late + 0
    late: request.qty * 10
    # its own previous value
    count: count + 1

print(state)
