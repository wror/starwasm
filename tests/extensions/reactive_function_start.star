# A function in a reactive variable's value on startup: the program fails
# (reactive_function.star has it in an update).
# status: 1
def double(x):
    return x * 2

n : 1
ops : {"a": [n, struct(f = double)]}
