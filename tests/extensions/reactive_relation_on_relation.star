# A relation triggered by a relation: a job per request (an implicit relation, given
# members on standard input), with the request's id; a request given again
# (the same id) recomputes its job. A job counts down on each tick, and is
# removed when it is done; busy sums over every job.
def total(xs):
    n = 0
    for x in xs:
        n += x
    return n

tick : 0

a job on request:
    name: request.name
    left on request, tick: request.qty ?? (job.left - 1)
    del: job.left <= 0

busy : total([j.left for j in job])

print("jobs", [(j.id, j.name, j.left) for j in job], "busy", busy)
