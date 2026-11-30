# frp: 7.9 workaround
# Switching between screens (7.9, figure 7.10): title (Play,
# Preferences), the game (Pause; it ends with Game Over), pause
# (Resume), preferences (Back), game over (Quit back to the title). Each
# screen's logic only exists, and only sees input, while it's shown; a
# new game starts with new state; pausing keeps the game's state and
# stops its clock. Sodium: each screen outputs a scene and an sChange
# stream, held and switched by the main loop; keeping a screen's state
# means holding on to its scene cell.
#
# starwasm has no logic to switch: one fold holds the current screen and
# the game's state, and the step function gates every input by screen
# (the book's advice too). Preserving the game's state while paused is
# free (it's just a field), and a new game is a reset of the field; but
# all screens' logic is in one function, and nothing is ever freed.
input:                        # a button press, or a clock tick
    kind: "tick"              # "tick", or a button: "play", "prefs", "back", "pause", "resume", "quit"
    option: ""                # for prefs: the option toggled

def game_step(g):             # the game: a score that counts ticks; over at 3
    return struct(score = g.score + 1, over = g.score + 1 >= 3)

def step(s, e):
    k = e.kind
    if s.screen == "title":
        if k == "play":
            return struct(screen = "game", game = struct(score = 0, over = False), prefs = s.prefs)
        if k == "prefs":
            return struct(screen = "prefs", game = s.game, prefs = s.prefs)
    elif s.screen == "prefs":
        if k == "back":
            return struct(screen = "title", game = s.game, prefs = s.prefs)
        if k == "toggle":
            return struct(screen = "prefs", game = s.game, prefs = sorted(set(s.prefs) ^ set([e.option])))
    elif s.screen == "game":
        if k == "pause":
            return struct(screen = "pause", game = s.game, prefs = s.prefs)
        if k == "tick":
            g = game_step(s.game)
            return struct(screen = "over" if g.over else "game", game = g, prefs = s.prefs)
    elif s.screen == "pause":
        if k == "resume":
            return struct(screen = "game", game = s.game, prefs = s.prefs)   # the same game
    elif s.screen == "over":
        if k == "quit":
            return struct(screen = "title", game = s.game, prefs = s.prefs)
    return s                  # input for another screen: ignored (gated)

START = struct(screen = "title", game = struct(score = 0, over = False), prefs = [])
state : step(state if state else START, input) if input.id > 1 else START
print("screen:", state.screen, "| score", state.game.score, "| prefs", state.prefs)
