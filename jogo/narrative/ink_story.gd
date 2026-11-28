## Interpretador de um subconjunto do Ink (inkle), em GDScript.
## Lê os arquivos .ink direto (sem compilar para JSON) e roda a história.
## Decisão do M3: sem .NET; dá para trocar pelo runtime oficial depois, porque
## os arquivos seguem a sintaxe do Ink.
##
## Suportado:
##   VAR nome = valor            CONST nome = valor        EXTERNAL fn(a, b)
##   == no ==   = subno          // comentário             TODO: ...
##   texto  # tag  # tag         {variavel}   {condicao: sim|não}
##   * [opção] # tags            + opção fixa             * {condicao} [opção]
##   * Antes [só na opção] depois (texto antes/depois impresso ao escolher)
##   -  (ponto de encontro depois das opções)              -> alvo   -> END / DONE
##   ~ var = expr   ~ var += expr   ~ fn(args)
##   {condicao:            (bloco condicional, uma linha por ramo)
##       ...
##   - else:
##       ...
##   }
## Não suportado (por ora): opções aninhadas (* *), túneis (->->), threads,
## listas, sequências {a|b|c} sem condição, funções definidas em Ink.
##
## Uso:
##   var s := InkStory.new(); s.load_source(texto) ou s.load_files([...])
##   s.start("no"); while true: var r := s.next()
##     r.type == "line"    → r.text, r.tags (Array[String])
##     r.type == "choices" → r.choices = [{index, text, tags}]; s.choose(i)
##     r.type == "end"
class_name InkStory
extends RefCounted

signal variable_changed(name: String, value: Variant)

## Objeto que implementa as funções EXTERNAL (métodos com o mesmo nome).
var host: Object

var variables := {}
var visits := {}            # "no" e "no.subno" → vezes visitado
var externals := {}

var _ops: Array = []        # bytecode
var _labels := {}           # "no" / "no.subno" → ip
var _ip := -1
var _pending: Dictionary = {}
var _current_knot := ""
var _errors: Array[String] = []
var _group_count := {}

# ---------------------------------------------------------------- carga
func load_files(paths: Array) -> void:
	var src := ""
	for p in paths:
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			_err("não abriu %s" % p)
			continue
		src += f.get_as_text() + "\n"
	load_source(src)

func errors() -> Array[String]:
	return _errors

func _err(msg: String) -> void:
	_errors.append(msg)
	push_warning("Ink: " + msg)

class Line:
	var indent := 0
	var text := ""
	var num := 0

func load_source(src: String) -> void:
	var lines: Array = []
	var n := 0
	for raw in src.split("\n"):
		n += 1
		var t: String = raw
		var cpos := _comment_pos(t)
		if cpos >= 0:
			t = t.substr(0, cpos)
		if t.strip_edges() == "":
			continue
		var l := Line.new()
		l.indent = t.length() - t.lstrip(" \t").length()
		l.text = t.strip_edges()
		l.num = n
		lines.append(l)
	_compile(lines)

static func _comment_pos(t: String) -> int:
	var in_str := false
	for i in t.length() - 1:
		if t[i] == '"':
			in_str = not in_str
		if not in_str and t[i] == "/" and t[i + 1] == "/":
			# não confundir com URL (http://)
			if i > 0 and t[i - 1] == ":":
				continue
			return i
	return -1

# ---------------------------------------------------------------- compilação
func _emit(op: Array) -> int:
	_ops.append(op)
	return _ops.size() - 1

func _compile(lines: Array) -> void:
	var i := 0
	var knot := ""
	# texto solto antes do primeiro nó vira o nó "__inicio"
	_labels["__inicio"] = 0
	while i < lines.size():
		var l: Line = lines[i]
		var t := l.text
		if t.begins_with("VAR ") or t.begins_with("CONST "):
			var body := t.substr(t.find(" ") + 1)
			var eq := body.find("=")
			if eq > 0:
				var name := body.substr(0, eq).strip_edges()
				variables[name] = _literal(body.substr(eq + 1).strip_edges())
			i += 1
			continue
		if t.begins_with("EXTERNAL "):
			var sig := t.substr(9).strip_edges()
			externals[sig.substr(0, sig.find("(")).strip_edges()] = true
			i += 1
			continue
		if t.begins_with("INCLUDE ") or t.begins_with("TODO"):
			i += 1
			continue
		if t.begins_with("=="):
			knot = t.replace("=", "").strip_edges().split(" ")[0]
			_emit(["end"])  # um nó nunca "cai" no seguinte
			_labels[knot] = _ops.size()
			_current_knot = knot
			i += 1
			continue
		if t.begins_with("= ") or (t.begins_with("=") and not t.begins_with("==")):
			var st := t.substr(1).strip_edges().split(" ")[0]
			_labels[knot + "." + st] = _ops.size()
			i += 1
			continue
		i = _compile_statement(lines, i, knot)
	_emit(["end"])
	_current_knot = ""

## Compila uma instrução a partir da linha i; devolve a próxima linha.
func _compile_statement(lines: Array, i: int, knot: String) -> int:
	var l: Line = lines[i]
	var t := l.text
	if t.begins_with("*") or t.begins_with("+"):
		return _compile_choices(lines, i, knot)
	if t.begins_with("~"):
		_compile_tilde(t.substr(1).strip_edges())
		return i + 1
	if t.begins_with("->"):
		_emit(["divert", t.substr(2).strip_edges(), knot])
		return i + 1
	if t.begins_with("{") and t.ends_with(":") and t.count("}") == 0:
		return _compile_block_cond(lines, i, knot)
	if t == "-" or (t.begins_with("- ") and not t.begins_with("- else")):
		# ponto de encontro solto: só o texto depois do "-"
		var rest := t.substr(1).strip_edges()
		if rest != "":
			_compile_text(rest, knot)
		return i + 1
	_compile_text(t, knot)
	return i + 1

func _compile_text(t: String, knot: String) -> void:
	# linha inteira condicional com desvio: {cond: -> alvo} / {cond: texto -> alvo|outro}
	if t.begins_with("{") and t.ends_with("}") and t.contains("->") and t.find(":") > 0:
		var inner := t.substr(1, t.length() - 2)
		var colon := _cond_colon(inner)
		var branches := inner.substr(colon + 1).split("|")
		var jif := _emit(["jif", inner.substr(0, colon).strip_edges(), -1])
		_compile_text(branches[0].strip_edges(), knot)
		if branches.size() > 1:
			var jmp := _emit(["jump", -1])
			_ops[jif][2] = _ops.size()
			_compile_text(branches[1].strip_edges(), knot)
			_ops[jmp][1] = _ops.size()
		else:
			_ops[jif][2] = _ops.size()
		return
	var divert := ""
	var dpos := t.find("->")
	if dpos >= 0:
		divert = t.substr(dpos + 2).strip_edges()
		t = t.substr(0, dpos).strip_edges()
	var parts := _split_tags(t)
	if parts[0] != "" or not (parts[1] as Array).is_empty():
		_emit(["text", parts[0], parts[1]])
	if divert != "":
		_emit(["divert", divert, knot])

static func _split_tags(t: String) -> Array:
	var tags: Array[String] = []
	var hash := -1
	var depth := 0
	for k in t.length():
		if t[k] == "{":
			depth += 1
		elif t[k] == "}":
			depth -= 1
		elif t[k] == "#" and depth == 0:
			hash = k
			break
	if hash < 0:
		return [t.strip_edges(), tags]
	var text := t.substr(0, hash).strip_edges()
	for tg in t.substr(hash + 1).split("#"):
		var s := tg.strip_edges()
		if s != "":
			tags.append(s)
	return [text, tags]

func _compile_tilde(code: String) -> void:
	for op in ["+=", "-="]:
		var p := code.find(op)
		if p > 0:
			var name := code.substr(0, p).strip_edges()
			_emit(["assign", name, "%s %s (%s)" % [name, op[0], code.substr(p + 2).strip_edges()]])
			return
	var eq := code.find("=")
	if eq > 0 and code[eq + 1] != "=" and not code.substr(0, eq).contains("("):
		_emit(["assign", code.substr(0, eq).strip_edges(), code.substr(eq + 1).strip_edges()])
	else:
		_emit(["eval", code])

## Bloco: "{cond:" ... "- else:" ... "}" (ramos com instruções simples).
func _compile_block_cond(lines: Array, i: int, knot: String) -> int:
	var first: String = (lines[i] as Line).text
	var cond := first.substr(1, first.length() - 2).strip_edges()
	var jif := _emit(["jif", cond, -1])
	var jumps: Array[int] = []
	i += 1
	while i < lines.size():
		var t: String = (lines[i] as Line).text
		if t == "}":
			i += 1
			break
		if t.begins_with("- else") or (t.begins_with("- ") and t.ends_with(":")):
			jumps.append(_emit(["jump", -1]))
			_ops[jif][2] = _ops.size()
			if not t.begins_with("- else"):
				var c2 := t.substr(2, t.length() - 3).strip_edges()
				jif = _emit(["jif", c2, -1])
			else:
				jif = -1
			i += 1
			continue
		i = _compile_statement(lines, i, knot)
	if jif >= 0:
		_ops[jif][2] = _ops.size()
	for j in jumps:
		_ops[j][1] = _ops.size()
	return i

## Grupo de opções no mesmo nível, com seus corpos, até o ponto de encontro.
func _compile_choices(lines: Array, i: int, knot: String) -> int:
	var choices: Array = []
	var group := _emit(["choices", choices, -1])
	# vários grupos no mesmo nó precisam de ids diferentes (opções "*" somem
	# depois de escolhidas pelo id)
	var group_n: int = _group_count.get(knot, 0)
	_group_count[knot] = group_n + 1
	var ends: Array[int] = []
	while i < lines.size():
		var l: Line = lines[i]
		var t := l.text
		if not (t.begins_with("*") or t.begins_with("+")):
			break
		var sticky := t.begins_with("+")
		var body := t.substr(1).strip_edges()
		if body.begins_with("*") or body.begins_with("+"):
			_err("linha %d: opções aninhadas não são suportadas" % l.num)
			body = body.lstrip("*+ ")
		var cond := ""
		if body.begins_with("{"):
			var close := body.find("}")
			cond = body.substr(1, close - 1)
			body = body.substr(close + 1).strip_edges()
		var parts := _split_tags(body)
		var text: String = parts[0]
		var divert := ""
		var dp := text.find("->")
		if dp >= 0:
			divert = text.substr(dp + 2).strip_edges()
			text = text.substr(0, dp).strip_edges()
		var shown := text
		var printed := text
		var lb := text.find("[")
		var rb := text.find("]")
		if lb >= 0 and rb > lb:
			shown = (text.substr(0, lb) + text.substr(lb + 1, rb - lb - 1)).strip_edges()
			printed = (text.substr(0, lb) + text.substr(rb + 1)).strip_edges()
		var c := {"text": shown, "tags": parts[1], "sticky": sticky, "cond": cond, "ip": _ops.size(),
			"id": "%s.%d" % [knot, choices.size()] if group_n == 0 else "%s.g%d.%d" % [knot, group_n, choices.size()], "line": l.num}
		choices.append(c)
		if printed != "":
			_emit(["text", printed, parts[1]])
		if divert != "":
			_emit(["divert", divert, knot])
		i += 1
		# corpo: linhas mais indentadas que a opção (ou até a próxima opção / "-")
		while i < lines.size():
			var bl: Line = lines[i]
			var bt := bl.text
			if bt.begins_with("*") or bt.begins_with("+"):
				break
			if (bt == "-" or bt.begins_with("- ")) and not bt.begins_with("- else") and bl.indent <= l.indent:
				break
			if bt.begins_with("==") or (bt.begins_with("=") and not bt.begins_with("==")):
				break
			i = _compile_statement(lines, i, knot)
		ends.append(_emit(["jump", -1]))
	var gather := _ops.size()
	_ops[group][2] = gather
	for e in ends:
		_ops[e][1] = gather
	# a linha do ponto de encontro ("- texto") é compilada por quem chamou
	return i

static func _literal(v: String) -> Variant:
	if v.begins_with('"') and v.ends_with('"'):
		return v.substr(1, v.length() - 2)
	if v == "true":
		return true
	if v == "false":
		return false
	if v.is_valid_int():
		return int(v)
	if v.is_valid_float():
		return float(v)
	return v

# ---------------------------------------------------------------- execução
func has_knot(knot: String) -> bool:
	return _labels.has(knot)

func start(knot: String) -> void:
	if not _labels.has(knot):
		_err("nó inexistente: %s" % knot)
		_ip = -1
		return
	_ip = _labels[knot]
	_current_knot = knot.split(".")[0]
	_visit(knot)
	_pending = {}

func _visit(label: String) -> void:
	visits[label] = int(visits.get(label, 0)) + 1
	if label.contains("."):
		visits[label.split(".")[0]] = int(visits.get(label.split(".")[0], 0))

func _resolve(target: String, knot: String) -> String:
	if target == "END" or target == "DONE":
		return target
	if _labels.has(knot + "." + target):
		return knot + "." + target
	if _labels.has(target):
		return target
	_err("desvio para alvo inexistente: %s" % target)
	return "END"

## Próximo resultado: linha, opções ou fim.
func next() -> Dictionary:
	if not _pending.is_empty():
		return _pending
	var guard := 0
	while _ip >= 0 and _ip < _ops.size():
		guard += 1
		if guard > 10000:
			_err("laço infinito")
			break
		var op: Array = _ops[_ip]
		match op[0]:
			"text":
				_ip += 1
				var txt := _interpolate(op[1])
				# linha condicional que não aparece: some, mesmo com locutor
				var only_speaker := true
				for tg in op[2]:
					if not String(tg).begins_with("fala:"):
						only_speaker = false
				if txt == "" and only_speaker:
					continue
				return {"type": "line", "text": txt, "tags": op[2]}
			"assign":
				set_variable(op[1], evaluate(op[2]))
				_ip += 1
			"eval":
				evaluate(op[1])
				_ip += 1
			"jif":
				_ip = _ip + 1 if _truthy(evaluate(op[1])) else op[2]
			"jump":
				_ip = op[1]
			"divert":
				var tgt := _resolve(op[1], op[2])
				if tgt == "END" or tgt == "DONE":
					_ip = -1
					break
				_ip = _labels[tgt]
				_current_knot = tgt.split(".")[0]
				_visit(tgt)
			"choices":
				var list: Array = []
				for c in op[1]:
					if not c.sticky and int(visits.get("__op_" + c.id, 0)) > 0:
						continue
					if c.cond != "" and not _truthy(evaluate(c.cond)):
						continue
					list.append({"index": list.size(), "text": _interpolate(c.text), "tags": c.tags, "id": c.id, "_c": c})
				if list.is_empty():
					_ip = op[2]  # sem opções: segue o ponto de encontro
					continue
				_pending = {"type": "choices", "choices": list}
				return _pending
			"end":
				_ip = -1
				break
	return {"type": "end"}

func choose(index: int) -> Dictionary:
	if _pending.is_empty() or _pending.type != "choices":
		return {}
	var c: Dictionary = _pending.choices[index]
	var raw: Dictionary = c._c
	visits["__op_" + raw.id] = int(visits.get("__op_" + raw.id, 0)) + 1
	_ip = raw.ip
	_pending = {}
	return c

# ---------------------------------------------------------------- variáveis e expressões
func set_variable(name: String, value: Variant) -> void:
	if variables.get(name) != value:
		variables[name] = value
		variable_changed.emit(name, value)
	else:
		variables[name] = value

func get_variable(name: String, default: Variant = null) -> Variant:
	return variables.get(name, default)

static func _truthy(v: Variant) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	if v is String:
		return v != ""
	return true

func _ink_to_gd(expr: String) -> String:
	var e := expr.replace("&&", " and ").replace("||", " or ")
	# "!" isolado vira not (sem mexer em !=)
	var out := ""
	for i in e.length():
		var ch := e[i]
		if ch == "!" and (i + 1 >= e.length() or e[i + 1] != "="):
			out += " not "
		else:
			out += ch
	# nós/subnós usados como contagem de visitas: "no.subno" → no__subno
	for label in _labels:
		if label.contains(".") and out.contains(label):
			out = out.replace(label, label.replace(".", "__"))
	return out

func evaluate(expr: String) -> Variant:
	var code := _ink_to_gd(expr)
	var names: PackedStringArray = []
	var values: Array = []
	for k in variables:
		names.append(k)
		values.append(variables[k])
	for label in _labels:
		var n: String = label.replace(".", "__")
		if not variables.has(n) and not label.begins_with("__"):
			names.append(n)
			values.append(int(visits.get(label, 0)))
	var ex := Expression.new()
	if ex.parse(code, names) != OK:
		_err("expressão inválida: %s (%s)" % [expr, ex.get_error_text()])
		return null
	var r: Variant = ex.execute(values, host, false)
	if ex.has_execute_failed():
		_err("falhou ao avaliar: %s" % expr)
		return null
	return r

## Posição do ":" que separa condição e texto (fora de aspas), ou -1.
static func _cond_colon(inner: String) -> int:
	var in_str := false
	for k in inner.length():
		if inner[k] == '"':
			in_str = not in_str
		elif inner[k] == ":" and not in_str:
			return k
	return -1

## {var} e {cond: sim|não} dentro do texto.
func _interpolate(t: String) -> String:
	var out := ""
	var i := 0
	while i < t.length():
		var ch := t[i]
		if ch == "{":
			var depth := 1
			var j := i + 1
			while j < t.length() and depth > 0:
				if t[j] == "{":
					depth += 1
				elif t[j] == "}":
					depth -= 1
				j += 1
			var inner := t.substr(i + 1, j - i - 2)
			var colon := _cond_colon(inner)
			if colon >= 0:
				var cond := inner.substr(0, colon)
				var branches := inner.substr(colon + 1).split("|")
				var yes := _truthy(evaluate(cond))
				out += _interpolate(branches[0] if yes else (branches[1] if branches.size() > 1 else ""))
			else:
				out += str(evaluate(inner))
			i = j
			continue
		out += ch
		i += 1
	return out.strip_edges()

# ---------------------------------------------------------------- estado (save)
func state_to_dict() -> Dictionary:
	return {"variables": variables.duplicate(true), "visits": visits.duplicate(true)}

func state_from_dict(d: Dictionary) -> void:
	for k in d.get("variables", {}):
		variables[k] = d.variables[k]
	visits = d.get("visits", {}).duplicate(true)
