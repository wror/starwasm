# ext/component.star — reactive components (EXTENSIONS.md, "Components").
#
#   def spinner(plus, minus, init = 0):        # a component: a def whose body
#       value on plus, minus: ...              # holds reactive definitions
#       text : str(value ?? init)
#       return struct(value = value ?? init, text = text)
#
#   s1 : spinner(plus1, minus1)                # an instance
#   s2 : spinner(plus2, minus2, init = 10)
#
# An AST pass on the main module, before ext/reactive.star's transform (and
# the type checker's inference): each instance is expanded in place into
# the component's definitions, renamed under the instance (`value` becomes
# the reactive variable `s1.value`, a name the program can't write, so
# instances can't clash), with the arguments substituted for the
# parameters (a reactive variable passed is read by reference; any other
# argument is an expression evaluated where the parameter is read), then
# `s1 : <the return value>`, so the program reads an instance's outputs as
# fields (`s1.text`). Components can instantiate components. The
# component's def itself is removed: it isn't a function at run time.

def expand_components(stmts):
    """stmts with the components' defs removed and their instances
    expanded; and the errors, as [(pos, message)]."""
    comps = {}
    for s in stmts:
        if s["kind"] == "def" and _is_component(s):
            comps[s["name"]] = s
    if not comps:
        errors = [(s["whenpos"], "only an instance of a component can have a condition (name when cond: component(...))")
                  for s in stmts if s["kind"] == "reactive" and s.get("when") != None and not s.get("relation", False)]
        return stmts, errors
    errors = []
    for c in comps.values():
        _check_body(c, comps, errors)
    out = []
    for s in stmts:
        if s["kind"] == "def" and s["name"] in comps:
            continue
        if s["kind"] == "reactive" and _component_of(s["value"], comps) != None:
            if s.get("relation", False) or s.get("on") != None:
                errors.append((s["pos"], "an instance of a component is a plain definition (name : " + s["value"]["fn"]["id"] + "(...)), not a relation or one with triggers"))
                continue
            out.extend(_instantiate(s["name"], s["value"], comps, s["pos"], [], errors, None, s.get("when")))
            continue
        if s["kind"] == "reactive" and s.get("when") != None and not s.get("relation", False):
            errors.append((s["whenpos"], "only an instance of a component can have a condition (name when cond: component(...))"))
            continue
        _no_calls(s, comps, errors)
        out.append(s)
    return out, errors

def _is_component(d):
    """A def holding reactive definitions and ending with a return. (Without
    the return it isn't one: its reactive definitions are just misplaced,
    which ext/reactive.star reports.)"""
    if not d["body"] or d["body"][-1]["kind"] != "return":
        return False
    for s in d["body"]:
        if s["kind"] == "reactive":
            return True
    return False

def _component_of(e, comps):
    if e.get("kind") == "call" and e["fn"]["kind"] == "name" and e["fn"]["id"] in comps:
        return comps[e["fn"]["id"]]
    return None

def _check_body(c, comps, errors):
    """A component's body: reactive definitions (lone ones, with or
    without triggers, struct blocks, instances of components), then a
    return; a docstring may come first."""
    body = c["body"]
    for i, s in enumerate(body):
        k = s["kind"]
        if k == "reactive":
            if s.get("relation", False):
                errors.append((s["pos"], "a component (" + c["name"] + ") can't define a relation: only lone reactive variables"))
            if s.get("when") != None and _component_of(s["value"], comps) == None:
                errors.append((s["whenpos"], "only an instance of a component can have a condition (name when cond: component(...))"))
            continue
        if k == "return" and i == len(body) - 1 and s["value"] != None:
            continue
        if k == "expr" and i == 0 and s["x"]["kind"] == "string":
            continue
        errors.append((s["pos"], "a component (" + c["name"] + ") holds reactive definitions and ends with `return <outputs>`: no other statements"))
    for p in c["params"]:
        if p["star"]:
            errors.append((p["pos"], "a component's parameters are named: no *args or **kwargs"))

def _no_calls(x, comps, errors):
    """Report a call of a component anywhere but as an instance."""
    t = type(x)
    if t == "dict":
        if x.get("kind") == "call" and x["fn"].get("kind") == "name" and x["fn"]["id"] in comps:
            errors.append((x["pos"], "component " + x["fn"]["id"] + " can only be instantiated by a top-level reactive definition (name : " + x["fn"]["id"] + "(...))"))
        for v in x.values():
            _no_calls(v, comps, errors)
    elif t == "list" or t == "tuple":
        for v in x:
            _no_calls(v, comps, errors)

def _bind(c, call, errors):
    """The arguments of an instance by parameter: name -> expression."""
    params = c["params"]
    env = {}
    i = 0
    for a in call["args"]:
        if a["star"]:
            errors.append((a["value"]["pos"], "an instance's arguments can't be *args or **kwargs"))
        elif a["name"] == None:
            if i >= len(params):
                errors.append((a["value"]["pos"], "component " + c["name"] + " takes " + str(len(params)) + " arguments"))
            else:
                env[params[i]["name"]] = a["value"]
            i += 1
        else:
            if a["name"] not in [p["name"] for p in params]:
                errors.append((a["value"]["pos"], "component " + c["name"] + " has no parameter " + a["name"]))
            elif a["name"] in env:
                errors.append((a["value"]["pos"], "argument " + a["name"] + " given twice"))
            else:
                env[a["name"]] = a["value"]
    for p in params:
        if p["name"] not in env:
            if p["default"] != None:
                env[p["name"]] = p["default"]
            else:
                errors.append((call["pos"], "component " + c["name"] + " needs an argument for " + p["name"]))
                env[p["name"]] = {"kind": "name", "id": "None", "pos": call["pos"]}
    return env

def _instantiate(inst, call, comps, posn, stack, errors, guard = None, cond = None):
    """The statements of instance inst of component call["fn"]: its
    definitions renamed under inst, then inst : <its return value>. With a
    condition (`inst when cond: c(...)`), first the instance's guard,
    inst.(when), and each definition says it is guarded: it exists only
    when the guard is True (ext/reactive.star). guard: the guard of the
    instance that this one is part of, if any (a nested instance's guard
    is both)."""
    c = comps[call["fn"]["id"]]
    if c["name"] in stack:
        errors.append((posn, "component " + c["name"] + " instantiates itself (" + " -> ".join(stack + [c["name"]]) + ")"))
        return []
    pre = []
    if cond != None:
        g = inst + ".(when)"
        test = cond if guard == None else {"kind": "binop", "op": "and", "x": {"kind": "name", "id": guard, "pos": posn}, "y": cond, "pos": posn}
        value = {"kind": "binop", "op": "??", "pos": posn, "x": {"kind": "call", "pos": posn, "fn": {"kind": "name", "id": "bool", "pos": posn},
                 "args": [{"name": None, "star": "", "value": test}], "lparen": posn}, "y": {"kind": "name", "id": "False", "pos": posn}}
        pre.append({"kind": "reactive", "name": g, "pos": posn, "colon": posn, "value": value, "guard_of": inst})
        guard = g
    env = _bind(c, call, errors)
    locals = [s["name"] for s in c["body"] if s["kind"] == "reactive"]
    for n in locals:
        if n in env:
            errors.append((posn, "component " + c["name"] + " defines " + n + ", which is also a parameter"))
        env[n] = {"kind": "name", "id": inst + "." + n, "pos": posn}
    out = []
    for s in c["body"]:
        if s["kind"] != "reactive":
            continue
        inner = _component_of(s["value"], comps)
        if inner != None:
            sub = dict(s["value"])
            sub["args"] = [dict(a, value = _subst(a["value"], env, {})) for a in s["value"]["args"]]
            out.extend(_instantiate(inst + "." + s["name"], sub, comps, s["pos"], stack + [c["name"]], errors, guard,
                                    _subst(s["when"], env, {}) if s.get("when") != None else None))
            continue
        d = dict(s)
        d["name"] = inst + "." + s["name"]
        d["value"] = _subst(s["value"], env, {})
        if s.get("on") != None:
            d["on"] = []
            for tr in s["on"]:
                v = env.get(tr["id"])
                if v == None:
                    d["on"].append(tr)  # a reactive variable of the program
                elif v["kind"] == "name":
                    d["on"].append({"id": v["id"], "pos": tr["pos"]})
                else:
                    errors.append((tr["pos"], "trigger " + tr["id"] + " of " + c["name"] + "." + s["name"] + " must be given a reactive variable, not an expression"))
        d.pop("when", None)
        d.pop("whenpos", None)
        if guard != None:
            d["guard"] = guard
        out.append(d)
    ret = c["body"][-1] if c["body"] and c["body"][-1]["kind"] == "return" else None
    value = _subst(ret["value"], env, {}) if ret != None else {"kind": "name", "id": "None", "pos": posn}
    last = {"kind": "reactive", "name": inst, "pos": posn, "colon": posn, "value": value, "instance": c["name"]}
    if guard != None:
        last["guard"] = guard
    out.append(last)
    return pre + out

def _subst(e, env, bound):
    """A copy of expression e with each free name in env replaced by a copy
    of its expression (names bound in e, by a comprehension or a lambda,
    aren't replaced)."""
    t = type(e)
    if t == "list" or t == "tuple":
        return [_subst(x, env, bound) for x in e]
    if t != "dict":
        return e
    k = e.get("kind")
    if k == "name":
        if e["id"] in env and not bound.get(e["id"], False):
            return _copy(env[e["id"]])
        return dict(e)
    if k == "comp":
        out = dict(e)
        b = dict(bound)
        clauses = []
        for cl in e["clauses"]:
            c2 = dict(cl)
            if cl["kind"] == "for":
                c2["iter"] = _subst(cl["iter"], env, b)
                for n in _target_names(cl["target"]):
                    b[n] = True
                c2["target"] = _copy(cl["target"])
            else:
                c2["test"] = _subst(cl["test"], env, b)
            clauses.append(c2)
        out["clauses"] = clauses
        out["body"] = _subst(e["body"], env, b)
        return out
    if k == "lambda":
        out = dict(e)
        b = dict(bound)
        params = []
        for p in e["params"]:
            p2 = dict(p)
            if p.get("default") != None:
                p2["default"] = _subst(p["default"], env, bound)
            params.append(p2)
            b[p["name"]] = True
        out["params"] = params
        out["body"] = _subst(e["body"], env, b)
        return out
    return {key: _subst(v, env, bound) for key, v in e.items()}

def _target_names(t):
    if t.get("kind") == "name":
        return [t["id"]]
    out = []
    for x in t.get("elems", []):
        out.extend(_target_names(x))
    return out

def _copy(x):
    t = type(x)
    if t == "dict":
        return {k: _copy(v) for k, v in x.items()}
    if t == "list":
        return [_copy(v) for v in x]
    if t == "tuple":
        return tuple([_copy(v) for v in x])
    return x
