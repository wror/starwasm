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
# Here it is one flat program (there are no modules: see c03), and
# each fold is a definition with triggers: recomputed only when one of
# its events fires, reading the rest as snapshots, with the events that
# didn't fire reading as None.
#   - The life cycle is triggered by the nozzles and the point of sale
#     (no tags: the nozzles carry their fuel), the meter by pulses and
#     the point of sale.
#   - capturePrice is a snapshot of the fuel's price at sStart:
#     `fill_price on starts: ...`.
#   - The keypad's gate reads keypadActive, which Preset computes from
#     the keypad's own value: a cycle, a CellLoop in Sodium. Here the
#     keypad's fold, triggered by keys (and the point of sale's clear),
#     computes it from its own previous value (a self-reference sees the
#     old value, as Sodium's snapshot of the loop does), reading dollars
#     and liters as snapshots.
#   - Output streams (beep, sale complete) are a counter and an event,
#     printed by observers.
# Before triggers, each fold read a merge of tagged events, the price
# capture remembered the count of starts it last saw, the keypad
# remembered the id of the last key (every pulse re-ran it on that key),
# and sale needed a NO_SALE value (see ANALYSIS.md).

# ---- inputs
nozzle1:
    fuel: 1
    up: False
nozzle2:
    fuel: 2
    up: False
nozzle3:
    fuel: 3
    up: False
clear_sale:                   # from the point of sale: unlock the pump
    cleared: True
keypad:
    key: ""                   # "0" to "9", or "C"
pulses:
    n: 0
calibration : 0.1             # liters per pulse
price1 : 2.0
price2 : 2.5
price3 : 3.0

# ---- life cycle and point of sale: IDLE -> FILLING -> POS -> IDLE
def phase_step(p, nozzles, cleared):
    for e in nozzles:
        if e.up and p.phase == "IDLE":
            p = struct(phase = "FILLING", fuel = e.fuel, flowing = e.fuel, starts = p.starts + 1, ends = p.ends)
        elif not e.up and p.phase == "FILLING" and e.fuel == p.fuel:
            p = struct(phase = "POS", fuel = p.fuel, flowing = 0, starts = p.starts, ends = p.ends + 1)
        # (else ignored in this phase: Sodium's gate)
    if cleared and p.phase == "POS":
        p = struct(phase = "IDLE", fuel = 0, flowing = 0, starts = p.starts, ends = p.ends)
    return p

P0 = struct(phase = "IDLE", fuel = 0, flowing = 0, starts = 0, ends = 0)
pos on nozzle1, nozzle2, nozzle3, clear_sale: phase_step(pos if pos else P0,
    [n for n in [nozzle1 ?? False, nozzle2 ?? False, nozzle3 ?? False] if n], clear_sale ?? False)
st : pos ?? P0

# ---- fill: liters, captured price, dollars
def meter(total, pulses, cleared):
    return (0 if cleared else total) + (pulses.n if pulses else 0)

total on pulses, clear_sale: meter(total if total else 0, pulses ?? False, clear_sale ?? False)
liters : (total ?? 0) * calibration

def price_of(fuel, p1, p2, p3):
    return p1 if fuel == 1 else p2 if fuel == 2 else p3 if fuel == 3 else 0.0

starts : st.starts
fill_price on starts: price_of(st.fuel, price1, price2, price3)      # capturePrice
price : fill_price ?? 0.0
dollars : liters * price

# ---- keypad and preset
def speed_of(preset, price, dollars, liters):
    if preset == 0 or price == 0.0:
        return "FAST"
    if dollars >= preset:
        return "STOPPED"
    return "SLOW" if liters >= preset / price - 0.10 else "FAST"

def keypad_active_of(flowing, speed):
    return not flowing or speed == "FAST"

def key_step(k, key, cleared, active):
    if cleared:
        return struct(value = 0, beeps = k.beeps)
    if not key or not active or key.key == "":
        return k
    if key.key == "C":
        return struct(value = 0, beeps = k.beeps + 1)
    x10 = k.value * 10
    if x10 >= 1000:
        return k              # no beep
    return struct(value = x10 + int(key.key), beeps = k.beeps + 1)

K0 = struct(value = 0, beeps = 0)
kp on keypad, clear_sale: key_step(kp if kp else K0, keypad ?? False, clear_sale ?? False,
    keypad_active_of(st.flowing, speed_of(kp.value if kp else 0, price, dollars, liters)))
keys : kp ?? K0
speed : speed_of(keys.value, price, dollars, liters)
keypad_active : keypad_active_of(st.flowing, speed)

def delivery_of(flowing, speed):
    if not flowing or speed == "STOPPED":
        return "OFF"
    return speed + str(flowing)

delivery : delivery_of(st.flowing, speed)

# ---- outputs
def fmt2(x):                  # "%.2f": the % operator has no %f here
    c = int(x * 100 + 0.5)
    cents = str(c % 100)
    return str(c // 100) + "." + ("0" + cents if len(cents) == 1 else cents)

def price_lcd(fuel, active, fill_price, idle):
    if active:
        return fmt2(fill_price) if active == fuel else ""
    return fmt2(idle)

lcds : [price_lcd(1, st.fuel, price, price1), price_lcd(2, st.fuel, price, price2), price_lcd(3, st.fuel, price, price3)]
print("delivery %s | preset %d | $%s | %sL | prices %s" % (delivery, keys.value, fmt2(dollars), fmt2(liters), lcds))

clears on clear_sale: clears + 1
beeps : keys.beeps + (clears ?? 0)  # sBeep: NotifyPointOfSale's orElse the keypad's
print("beep", beeps)

ends : st.ends
sale on ends: struct(fuel = st.fuel, price = price, dollars = dollars, liters = liters)   # sSaleComplete
print("sale complete: fuel %d, %sL at %s = $%s" % (sale.fuel, fmt2(sale.liters), fmt2(sale.price), fmt2(sale.dollars))) if (sale ?? False) else None
