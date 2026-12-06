# A relation's condition (`a name when cond:`) says how long a member
# exists: after each computation of a member, one that cond is false of is
# removed (cond reads the member as the self-reference), and so are the
# members of relations triggered by it that have its id. A member computed
# again (its trigger changed) comes back if cond holds again.
a task:                       # from standard input
    name: ""
    left: 0

a todo when todo.left > 0:
    name: task.name
    left: task.left

a note on todo:               # a member per todo, gone with it
    text: todo.name + ": " + str(todo.left) + " left"

print("todo", [(t.id, t.name, t.left) for t in todo])
print("notes", [n.text for n in note])
