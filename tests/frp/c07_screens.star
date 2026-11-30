# frp: 7.9 direct
# Switching between screens (7.9, figure 7.10): title (Play,
# Preferences), the game (Pause; it ends with Game Over), pause
# (Resume), preferences (Back), game over (Quit back to the title). Each
# screen's logic only exists, and only sees input, while it's shown; a
# new game starts with new state; pausing keeps the game's state and
# stops its clock. Sodium: each screen outputs a scene and an sChange
# stream, held and switched by the main loop; keeping a screen's state
# means holding on to its scene cell.
#
# The game is a component, instantiated while its screen or the pause
# screen shows (`game : game_screen(...) while ...`): leaving it for the
# title ends it, and Play begins a new one, with fresh state (Sodium's
# switch to new logic); pausing keeps it (it is held, as the book's pause
# screen holds the game's scene) but stops its clock (it is given whether
# it's active). The screen is a definition with the input as trigger,
# reading whether the game is over as it was before the input (a forward
# reference: the game is below). Preferences are the program's, kept
# across visits. Before conditional instances, everything was one fold,
# and a new game was a reset of its field (see ANALYSIS.md).
input:                        # a button press, or a clock tick
    kind: "tick"              # "tick", or a button: "play", "prefs", "back", "toggle", "pause", "resume", "quit"
    option: ""                # for prefs: the option toggled

def game_screen(input, active):
    """The game: a score that counts ticks while active; over at 3."""
    score on input: (score if score else 0) + 1 if input.kind == "tick" and active and (score if score else 0) < 3 else None
    return struct(score = score ?? 0, over = (score ?? 0) >= 3)

def nav(s, k, over):
    if s == "title":
        return "game" if k == "play" else "prefs" if k == "prefs" else None
    if s == "prefs":
        return "title" if k == "back" else None
    if s == "game":
        return "title" if over and k == "quit" else "pause" if not over and k == "pause" else None
    if s == "pause":
        return "game" if k == "resume" else None
    return None               # input for another screen: ignored (gated)

screen on input: nav(screen if screen else "title", input.kind, game.over if game ?? False else False)   # (game: below)
sc : screen ?? "title"
game : game_screen(input, sc == "game") while sc in ("game", "pause")
prefs on input: sorted(set(prefs if prefs else []) ^ set([input.option])) if sc == "prefs" and input.kind == "toggle" else None

shown : "over" if (game.over if game ?? False else False) else sc
print("screen:", shown, "| score", game.score if game ?? False else 0, "| prefs", prefs ?? [])
