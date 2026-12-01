# frp: 2.13 direct
# typecheck: reactive variable 'recorded' may mutate a collection that existed before it was computed
# Referential transparency, "don't modify state visible outside the
# function" (table 2.1). Sodium relies on discipline. Here, once the first
# run ends, the module's non-reactive values are frozen: an update that
# mutates one fails (with contagious None, the error is reported and the
# update is rolled back; the program goes on), and the type checker
# rejects definitions that mutate what they didn't make
# (host/typecheck.mjs). Below, an observer keeps a log the "listener"
# way, and the first update stops it.
log = []
price : 1
total : price * 3
log.append(total)             # the first run may mutate: it runs once
print("log:", log)

def record(x):
    log.append(x)
    return x

recorded : record(total)      # an update would mutate log: refused
