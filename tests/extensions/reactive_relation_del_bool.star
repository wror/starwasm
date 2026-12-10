# A relation's field del must be a bool: anything else fails the update
# (reported, and recorded in the relation's errors).
a task:
    left: 0

a todo on task:
    left: task.left
    del: task.left            # an int, not a bool

print("todo", [t.left for t in todo], "| errors", [e.field for e in todoError])

# option:nocheck (it has type errors: this tests what the program does at run time)
