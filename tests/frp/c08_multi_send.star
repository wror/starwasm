# frp: 8.1.2 gap
# Multiple send()s in a single transaction (8.1.2): a stream has at most
# one event per transaction, so two sends to one StreamSink in an
# explicit transaction keep the last by default, or are combined by a
# function given to the sink: with (a, b) -> a + b, sending 1, then 5
# and 7 in one transaction, then 100 gives 1, 12, 100.
#
# An input line is a transaction, and a variable can be assigned twice
# on it: the last value wins (Sodium's default). There is no way to give
# a combining function, so 12 can't come out. And a transaction can't
# span lines: there is no Transaction.run grouping inputs.
s : 0
print("s:", s)
