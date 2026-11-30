# frp: 9.4 gap
# Measuring time (9.4, listing 9.7): a periodic timer firing every 1000
# ms, alongside "main" events sent about every 990 ms; each prints the
# time. Sodium's TimerSystem lets FRP logic ask for an alarm at a future
# time (periodic() holds the next alarm time), and the system fires it
# then: "1000 timer", "2000 timer", ... interleaved with the main events.
#
# starwasm can't ask for an alarm. The host sends inputs, and the program
# can only notice that a period has passed when the next input arrives
# (here, each main event, with its time). So the timer fires late (at the
# next main event: "1013 timer" instead of 1000), and never at all if no
# input comes. Timing has to be the host's job.
main:
    t: 0
PERIOD = 1000
alarm:
    next: PERIOD if not alarm.next else (alarm.next + PERIOD if main.t >= alarm.next else alarm.next)
    fired: main.t >= (alarm.next if alarm.next else PERIOD)
print("%d timer (due %d)" % (main.t, alarm.next - PERIOD)) if alarm.fired else None
print("%d main" % main.t) if main.id > 1 else None
