# frp: 4.11 workaround
# The complete petrol pump (sections 4.6 to 4.11, listing 4.14): liters
# from fuel pulses times calibration (4.6), dollars at the price captured
# when the fill started (4.7), the point-of-sale lock (4.8: after the
# nozzle is hung up, the sale is sent and the pump is locked until the
# point of sale clears it), a keypad for a preset dollar amount (4.9:
# up to three digits, beeping on each key that has an effect), and the
# preset itself (4.11: slow down near it, stop at it, and lock the
# keypad once slow). Sodium spreads this over modules (LifeCycle, Fill,
# NotifyPointOfSale, Keypad, Preset) wired by Inputs and Outputs, two
# StreamLoops and a CellLoop.
#
# Here it is one flat program (there are no modules: see c03), and:
#   - Each fold (pos, total, kp) reads a merge of tagged events.
#   - capturePrice (a snapshot of the fuel's price at sStart) is the
#     c02_translate pattern: fill.price is recomputed only when the
#     count of starts differs from the one it last saw.
#   - The keypad's gate reads keypadActive, which Preset computes from
#     the keypad's own value: a cycle, a CellLoop in Sodium. Here the
#     keypad's fold computes it from its own previous value (a
#     self-reference sees the old value, as Sodium's snapshot of the
#     loop does). But that makes kp read dollars and liters too, so
#     every pulse re-runs it on the last key: it records the id of the
#     last key it applied, and ignores the same key again (the stale
#     event problem, again).
#   - Output streams (beep, sale complete) are counters or values that
#     change once per event, printed by observers.

# ---- inputs
nozzle1:
    kind: "nozzle"
    fuel: 1
    up: False
nozzle2:
    kind: "nozzle"
    fuel: 2
    up: False
nozzle3:
    kind: "nozzle"
    fuel: 3
    up: False
clear_sale:                   # from the point of sale: unlock the pump
    kind: "clear"
    cleared: False
keypad:
    kind: "key"
    key: ""                   # "0" to "9", or "C"
pulses:
    kind: "pulses"
    n: 0
calibration : 0.1             # liters per pulse
price1 : 2.0
price2 : 2.5
price3 : 3.0

# ---- life cycle and point of sale: IDLE -> FILLING -> POS -> IDLE
pump_ev : nozzle1 ?? nozzle2 ?? nozzle3 ?? clear_sale

def phase_step(p, e):
    p = p ?? struct(phase = "IDLE", fuel = 0, flowing = 0, starts = 0, ends = 0)
    if e.kind == "nozzle" and e.up and p.phase == "IDLE":
        return struct(phase = "FILLING", fuel = e.fuel, flowing = e.fuel, starts = p.starts + 1, ends = p.ends)
    if e.kind == "nozzle" and not e.up and p.phase == "FILLING" and e.fuel == p.fuel:
        return struct(phase = "POS", fuel = p.fuel, flowing = 0, starts = p.starts, ends = p.ends + 1)
    if e.kind == "clear" and p.phase == "POS":
        return struct(phase = "IDLE", fuel = 0, flowing = 0, starts = p.starts, ends = p.ends)
    return p                  # ignored in this phase (Sodium's gate)

pos : phase_step(pos if pos else None, pump_ev)

# ---- fill: liters, captured price, dollars
meter_ev : clear_sale ?? pulses
total : 0 if meter_ev.kind == "clear" else (total if total else 0) + meter_ev.n
liters : total * calibration

def price_of(fuel, p1, p2, p3):
    return p1 if fuel == 1 else p2 if fuel == 2 else p3 if fuel == 3 else 0.0

fill:
    started: pos.starts
    price: price_of(pos.fuel, price1, price2, price3) if pos.starts != fill.started else (fill.price if fill.price else 0.0)
dollars : liters * fill.price

# ---- keypad and preset
def speed_of(preset, price, dollars, liters):
    if preset == 0 or price == 0.0:
        return "FAST"
    if dollars >= preset:
        return "STOPPED"
    return "SLOW" if liters >= preset / price - 0.10 else "FAST"

def keypad_active_of(flowing, speed):
    return not flowing or speed == "FAST"

def key_step(k, e, active):
    k = k ?? struct(value = 0, seen = 0, beeps = 0)
    if e.id == k.seen:
        return k              # already applied (a re-run for another reason)
    if e.kind == "clear":
        return struct(value = 0, seen = e.id, beeps = k.beeps)
    if not active or e.key == "":
        return struct(value = k.value, seen = e.id, beeps = k.beeps)
    if e.key == "C":
        return struct(value = 0, seen = e.id, beeps = k.beeps + 1)
    x10 = k.value * 10
    if x10 >= 1000:
        return struct(value = k.value, seen = e.id, beeps = k.beeps)   # no beep
    return struct(value = x10 + int(e.key), seen = e.id, beeps = k.beeps + 1)

key_ev : keypad ?? clear_sale
kp : key_step(kp if kp else None, key_ev, keypad_active_of(pos.flowing, speed_of(kp.value if kp else 0, fill.price, dollars, liters)))
speed : speed_of(kp.value, fill.price, dollars, liters)
keypad_active : keypad_active_of(pos.flowing, speed)

def delivery_of(flowing, speed):
    if not flowing or speed == "STOPPED":
        return "OFF"
    return speed + str(flowing)

delivery : delivery_of(pos.flowing, speed)

# ---- outputs
def fmt2(x):                  # "%.2f": the % operator has no %f here
    c = int(x * 100 + 0.5)
    cents = str(c % 100)
    return str(c // 100) + "." + ("0" + cents if len(cents) == 1 else cents)

def price_lcd(fuel, active, fill_price, idle):
    if active:
        return fmt2(fill_price) if active == fuel else ""
    return fmt2(idle)

lcds : [price_lcd(1, pos.fuel, fill.price, price1), price_lcd(2, pos.fuel, fill.price, price2), price_lcd(3, pos.fuel, fill.price, price3)]
print("delivery %s | preset %d | $%s | %sL | prices %s" % (delivery, kp.value, fmt2(dollars), fmt2(liters), lcds))

clears : clears + (1 if clear_sale.cleared else 0)
beeps : kp.beeps + clears     # sBeep: NotifyPointOfSale's orElse the keypad's
print("beep", beeps)

def make_sale(p, price, dollars, liters):
    return struct(n = p.ends, fuel = p.fuel, price = price, dollars = dollars, liters = liters)

# (sale needs a value before the first sale: falling back to its own
# previous value, which doesn't exist yet, would make every update that
# recomputes it fail, and be rolled back, with only saleError to say so)
NO_SALE = struct(n = 0, fuel = 0, price = 0.0, dollars = 0.0, liters = 0.0)
sale : make_sale(pos, fill.price, dollars, liters) if pos.phase == "POS" else (sale if sale else NO_SALE)
print("sale complete: fuel %d, %sL at %s = $%s" % (sale.fuel, fmt2(sale.liters), fmt2(sale.price), fmt2(sale.dollars))) if sale.n else None
