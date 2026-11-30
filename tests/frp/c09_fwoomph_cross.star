# frp: 9.2 workaround
# Position as a function of time (9.2, listings 9.4, 9.5): fwoomph (a
# circle whose radius goes up and down each second) and cross (two
# circles crossing, one moving horizontally, one vertically). Sodium's
# TimerSystem gives a time cell; the animation is a function of it,
# sampled by the animation loop at any frame rate ("rasterizing time").
#
# The model is the same: definitions are functions of time, and the host
# samples them by sending the time. What's missing is the TimerSystem:
# time is an ordinary input that the host must send (here, standard
# input), so the program can't say how time flows or ask for a frame.
time : 0.0
MAX = 200.0

def frac(t):
    return t - int(t)

def fwoomph(t):
    f = frac(t)
    return (f if f < 0.5 else 1.0 - f) * MAX

def cross_offset(t):
    f = frac(t)
    return (f - 0.25 if f < 0.5 else 0.75 - f) * 4.0 * 120

radius : fwoomph(time)
offset : cross_offset(time)
green : (offset, 0.0)
blue : (0.0, offset)
print("t=%s radius %d | green at %d,%d blue at %d,%d" % (time, int(radius), int(green[0]), int(green[1]), int(blue[0]), int(blue[1])))
