# frp: 11.2 workaround
# Promises (11.2, listings 11.4 to 11.6): a value available now or
# later; then() fires once when it is, whether it was delivered before
# (test 1, "Early") or after (test 2, "Late") the request; lift
# combines two promises, delivered when both are. Sodium builds it from
# once, hold of Optional, Operational.value and updates.
#
# The observer side is free: an observer runs whenever the value is
# there, so "early" and "late" are the same program (statement order is
# irrelevant). The natural model would be None until delivered (with
# contagious None, an expression over promises would be None until all
# are: lift for free), but it doesn't work: with contagious None, None
# can only be tested by `??` (`p if p else ...`, `type(p)` and `p ==
# None` are all None or don't compile), and once needs a self-reference
# whose first-run value (the identity) isn't None, so `p ?? deliver`
# keeps the identity. So "not delivered" is a sentinel, "", and lift is
# spelled out.
deliver1 : ""                 # the delivery streams (from the I/O)
deliver2 : ""
promise1 : promise1 if promise1 else deliver1                 # once
promise2 : promise2 if promise2 else deliver2
both : promise1 + " & " + promise2 if promise1 and promise2 else ""   # lift
print("then 1:", promise1) if promise1 else None
print("then 2:", promise2) if promise2 else None
print("then both:", both) if both else None
