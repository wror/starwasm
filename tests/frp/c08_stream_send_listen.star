# frp: 8.1.1 workaround
# Sending to and listening to a stream (listing 8.1): a StreamSink sX,
# sXPlus1 = sX.map(x -> x + 1), a listener printing it; send 1, 2, 3
# prints 2, 3, 4. Here sending is an input line, and listening an
# observer. A send of the same value again is an event in Sodium (it
# prints 4 again), but a computed variable that gets the same value
# doesn't change: x_plus_1 below misses the repeated 3. The struct
# version (each send a new value, by its implicit id) doesn't.
x : 0
x_plus_1 : x + 1
print("x + 1:", x_plus_1)

sx:
    v: 0
sx_plus_1:
    v: sx.v + 1
print("sx + 1:", sx_plus_1.v)
