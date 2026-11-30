## Síntese dos sons do jogo (M8). Nada de arquivo de áudio: cada som é gerado
## aqui, uma vez, ao abrir o jogo (Sound faz isso numa thread). A trilha do
## roteiro (§41) é econômica: vento, água, madeira, passos e silêncio.
## Tudo em mono, 22 050 Hz, normalizado; o volume de cada som fica em Sound.
extends RefCounted

const SR := 22050
const LOOP_FADE := 4096

# ------------------------------------------------------------------ utilidades

static func to_wav(buf: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var peak := 0.0001
	for v in buf:
		peak = maxf(peak, absf(v))
	var k := 0.92 / peak * 32767.0
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, clampi(int(buf[i] * k), -32768, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w

## Laço sem emenda: os últimos `fade` amostras são misturadas no começo.
## Gere n + LOOP_FADE amostras e passe aqui.
static func make_loop(x: PackedFloat32Array, fade := LOOP_FADE) -> PackedFloat32Array:
	var n := x.size() - fade
	var out := x.slice(0, n)
	for i in fade:
		var t := float(i) / fade
		out[i] = x[i] * t + x[n + i] * (1.0 - t)
	return out

static func noise(n: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(n)
	for i in n:
		b[i] = rng.randf() * 2.0 - 1.0
	return b

## Envelope aleatório suave: pontos a cada `step` segundos, entre lo e hi.
static func drift(n: int, step: float, lo: float, hi: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var pts := []
	var m := int(ceil(n / (step * SR))) + 2
	for i in m:
		pts.append(rng.randf_range(lo, hi))
	var e := PackedFloat32Array()
	e.resize(n)
	var seg := step * SR
	for i in n:
		var f := i / seg
		var j := int(f)
		var t := f - j
		t = t * t * (3.0 - 2.0 * t)
		e[i] = lerpf(pts[j], pts[j + 1], t)
	return e

## Filtro de estado variável (Chamberlin). mode: 0 grave, 1 banda, 2 agudo.
## fc pode variar por amostra (fcs) ou ser fixo; q é o amortecimento (0,1 estreito, 1,4 largo).
static func svf(x: PackedFloat32Array, fc: float, q: float, mode := 0, fcs := PackedFloat32Array()) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(x.size())
	var low := 0.0
	var band := 0.0
	var f := 2.0 * sin(PI * minf(fc, SR / 6.0) / SR)
	var varying := fcs.size() == x.size()
	for i in x.size():
		if varying and (i & 15) == 0:
			f = 2.0 * sin(PI * minf(fcs[i], SR / 6.0) / SR)
		low += f * band
		var high := x[i] - low - q * band
		band += f * high
		out[i] = low if mode == 0 else (band if mode == 1 else high)
	return out

static func add_into(dst: PackedFloat32Array, src: PackedFloat32Array, at: int, gain := 1.0) -> void:
	var n := mini(src.size(), dst.size() - at)
	for i in n:
		dst[at + i] += src[i] * gain

## Seno com frequência deslizando de f0 a f1, decaimento exponencial em `dec` s.
static func ping(dur: float, f0: float, f1: float, dec: float, attack := 0.002) -> PackedFloat32Array:
	var n := int(dur * SR)
	var b := PackedFloat32Array()
	b.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / SR
		var f := lerpf(f0, f1, float(i) / n)
		ph += TAU * f / SR
		var env := minf(t / attack, 1.0) * exp(-t / dec)
		b[i] = sin(ph) * env
	return b

## Ruído com envelope (ataque, decaimento exponencial).
static func burst(dur: float, dec: float, rng: RandomNumberGenerator, attack := 0.001) -> PackedFloat32Array:
	var b := noise(int(dur * SR), rng)
	for i in b.size():
		var t := float(i) / SR
		b[i] *= minf(t / attack, 1.0) * exp(-t / dec)
	return b

static func silence(dur: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(dur * SR))
	return b

# ------------------------------------------------------------------ ambientes (laços)

## Vento: ruído grave com rajadas lentas e um assobio fraco nas rajadas.
static func wind(sec: float, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(sec * SR) + LOOP_FADE
	var env := drift(n, 1.3, 0.25, 1.0, rng)
	var fcs := PackedFloat32Array()
	fcs.resize(n)
	var wh := PackedFloat32Array()
	wh.resize(n)
	for i in n:
		fcs[i] = 180.0 + 650.0 * env[i]
		wh[i] = 420.0 + 380.0 * env[i]
	var w := noise(n, rng)
	var low := svf(w, 0, 0.9, 0, fcs)
	var whistle := svf(noise(n, rng), 0, 0.06, 1, wh)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var e := env[i]
		out[i] = low[i] * e + whistle[i] * 0.05 * e * e * e
	return make_loop(out)

## Rio: chiado de banda média e bolhas (senos curtos que sobem).
static func river(sec: float, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(sec * SR) + LOOP_FADE
	var bed := svf(noise(n, rng), 1100.0, 0.9, 1)
	var low := svf(noise(n, rng), 260.0, 1.0, 0)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = bed[i] * 0.55 + low[i] * 0.5
	var count := int(sec * 55.0)
	for k in count:
		var f0 := rng.randf_range(450.0, 1500.0)
		var d := rng.randf_range(0.012, 0.04)
		add_into(out, ping(d * 2.5, f0, f0 * rng.randf_range(1.3, 1.9), d), rng.randi_range(0, n - 2000), rng.randf_range(0.08, 0.3))
	return make_loop(out)

## Cachoeira: ruído denso, mais grave, com tremor de amplitude.
static func waterfall(sec: float, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(sec * SR) + LOOP_FADE
	var a := svf(noise(n, rng), 1600.0, 1.0, 0)
	var b := svf(noise(n, rng), 140.0, 0.8, 0)
	var fl := drift(n, 0.15, 0.75, 1.0, rng)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = (a[i] * 0.7 + b[i] * 1.6) * fl[i]
	return make_loop(out)

## Chuva: chiado agudo e gotas (estalos curtos e brilhantes).
static func rain(sec: float, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(sec * SR) + LOOP_FADE
	var hiss := svf(noise(n, rng), 2600.0, 1.2, 2)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = hiss[i] * 0.35
	for k in int(sec * 140.0):
		var f := rng.randf_range(1800.0, 4800.0)
		add_into(out, ping(0.012, f, f * 0.8, 0.003), rng.randi_range(0, n - 400), rng.randf_range(0.1, 0.5))
	return make_loop(out)

## Mar (prólogo): ondas de ~7 s que sobem, quebram e recuam chiando.
static func sea(sec: float, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(sec * SR) + LOOP_FADE
	var env := PackedFloat32Array()
	env.resize(n)
	var period := sec / 2.0
	for i in n:
		var t := fmod(float(i) / SR, period) / period
		var swell := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.4, 1.0, t))
		env[i] = 0.18 + swell
	var fcs := PackedFloat32Array()
	fcs.resize(n)
	for i in n:
		fcs[i] = 250.0 + 1300.0 * env[i]
	var body := svf(noise(n, rng), 0, 0.9, 0, fcs)
	var hiss := svf(noise(n, rng), 3000.0, 1.2, 2)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := fmod(float(i) / SR, period) / period
		var recede := smoothstep(0.4, 0.55, t) * (1.0 - smoothstep(0.6, 0.95, t))
		out[i] = body[i] * env[i] + hiss[i] * recede * 0.35
	return make_loop(out)

## Onda quebrando: o estrondo grave cresce, estoura e vira chiado de espuma
## escorrendo pela areia. Contra a pedra (rock): estalo curto e seco, borrifo.
static func wave_crash(seed: int, rock := false) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var dur := 1.8 if rock else 3.6
	var n := int(dur * SR)
	var hit := 0.06 if rock else rng.randf_range(0.3, 0.45)
	var env := PackedFloat32Array()
	env.resize(n)
	var fcs := PackedFloat32Array()
	fcs.resize(n)
	for i in n:
		var t := float(i) / SR
		var e := smoothstep(0.0, hit, t) * exp(-maxf(t - hit, 0.0) / (0.3 if rock else 0.8))
		env[i] = e
		fcs[i] = 160.0 + (3200.0 if rock else 2200.0) * e
	var body := svf(noise(n, rng), 0, 0.8, 0, fcs)
	var hiss := svf(noise(n, rng), 2600.0, 1.0, 2)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / SR
		var wash := smoothstep(hit, hit + 0.25, t) * exp(-maxf(t - hit, 0.0) / (0.45 if rock else 1.3))
		var fade := 1.0 - smoothstep(dur - 0.3, dur, t)
		out[i] = (body[i] * env[i] * 1.3 + hiss[i] * wash * (0.7 if rock else 0.5)) * fade
	return out

## Grilos (noite): dois grilos em alturas e ritmos diferentes.
static func crickets(sec: float, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(sec * SR) + LOOP_FADE
	var out := PackedFloat32Array()
	out.resize(n)
	for c in 2:
		var f := 4100.0 + c * 520.0
		var rate := 28.0 + c * 6.0
		var group := 0.55 + c * 0.2
		var off := rng.randf() * group
		for i in n:
			var t := float(i) / SR + off
			var g := fmod(t, group) / group
			if g > 0.32:
				continue
			var pulse := 0.5 + 0.5 * sin(TAU * rate * t)
			out[i] += sin(TAU * f * t) * pulse * pulse * (0.6 - c * 0.2)
	return make_loop(out)

# ------------------------------------------------------------------ passos

## Um passo. surface: grama, terra, pedra, madeira, agua.
static func step(surface: String, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := silence(0.28)
	var thump_f := rng.randf_range(70.0, 105.0)
	match surface:
		"pedra":
			add_into(out, ping(0.12, thump_f * 1.4, thump_f, 0.025), 0, 0.9)
			add_into(out, svf(burst(0.03, 0.004, rng), 2800.0, 0.7, 2), 0, 0.9)
			add_into(out, svf(burst(0.05, 0.012, rng), 1400.0, 0.5, 1), int(0.012 * SR), 0.5)
		"madeira":
			add_into(out, ping(0.22, 175.0 * rng.randf_range(0.9, 1.1), 165.0, 0.06), 0, 1.0)
			add_into(out, ping(0.16, 410.0 * rng.randf_range(0.9, 1.1), 400.0, 0.035), 0, 0.5)
			add_into(out, svf(burst(0.02, 0.004, rng), 2000.0, 0.8, 2), 0, 0.5)
		"agua":
			var sp := burst(0.25, 0.07, rng, 0.01)
			var fcs := PackedFloat32Array()
			fcs.resize(sp.size())
			for i in sp.size():
				fcs[i] = lerpf(2400.0, 900.0, float(i) / sp.size())
			add_into(out, svf(sp, 0, 0.6, 1, fcs), 0, 1.0)
			for k in 3:
				var f := rng.randf_range(600.0, 1200.0)
				add_into(out, ping(0.05, f, f * 1.6, 0.02), int(rng.randf_range(0.04, 0.15) * SR), 0.25)
		"grama":
			add_into(out, ping(0.1, thump_f * 1.2, thump_f, 0.02), 0, 0.5)
			add_into(out, svf(burst(0.2, 0.05, rng, 0.012), 2600.0, 1.0, 2), 0, 0.8)
		_:  # terra
			add_into(out, ping(0.1, thump_f * 1.3, thump_f, 0.025), 0, 0.8)
			add_into(out, svf(burst(0.09, 0.025, rng, 0.004), 1200.0, 0.9, 0), 0, 0.9)
	return out

## Pé na poça: "plash". Respingo largo, gotas caindo de volta, bolhas.
static func puddle(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := silence(0.5)
	var sp := burst(0.32, 0.09, rng, 0.004)
	var fcs := PackedFloat32Array()
	fcs.resize(sp.size())
	for i in sp.size():
		fcs[i] = lerpf(3200.0, 1100.0, float(i) / sp.size())
	add_into(out, svf(sp, 0, 0.5, 1, fcs), 0, 1.0)
	add_into(out, ping(0.12, 140.0, 90.0, 0.03), 0, 0.5)
	for k in 7:
		var f := rng.randf_range(1400.0, 3600.0)
		add_into(out, ping(0.02, f, f * 0.85, 0.005), int(rng.randf_range(0.08, 0.35) * SR), rng.randf_range(0.15, 0.4))
	for k in 3:
		var f2 := rng.randf_range(500.0, 1000.0)
		add_into(out, ping(0.06, f2, f2 * 1.8, 0.025), int(rng.randf_range(0.03, 0.2) * SR), 0.3)
	return out

## Chão encharcado (grama e terra na chuva): pisada que afunda e solta.
static func mud(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := silence(0.32)
	add_into(out, ping(0.12, 95.0, 65.0, 0.03), 0, 0.8)
	var b := burst(0.22, 0.06, rng, 0.01)
	var fcs := PackedFloat32Array()
	fcs.resize(b.size())
	for i in b.size():
		fcs[i] = lerpf(900.0, 260.0, float(i) / b.size())
	add_into(out, svf(b, 0, 0.25, 1, fcs), 0, 1.1)
	# a sola soltando da lama
	var pull := burst(0.08, 0.025, rng, 0.02)
	add_into(out, svf(pull, 1500.0, 0.3, 1), int(0.14 * SR), 0.6)
	return out

## Armadura a cada passo: argolas e placas batendo (o peso de Aren).
static func armor(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := silence(0.2)
	for k in 5:
		var f := rng.randf_range(2600.0, 5200.0)
		add_into(out, ping(0.08, f, f, rng.randf_range(0.012, 0.03)), int(rng.randf_range(0.0, 0.07) * SR), rng.randf_range(0.2, 0.45))
	add_into(out, svf(burst(0.08, 0.02, rng), 3800.0, 0.5, 1), 0, 0.4)
	return out

# ------------------------------------------------------------------ combate

## Aço contra aço: modos inarmônicos. perfeita = mais aguda e longa.
static func clang(perfect: bool, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var f0 := (1150.0 if perfect else 880.0) * rng.randf_range(0.95, 1.05)
	var out := silence(0.9 if perfect else 0.6)
	var ratios := [1.0, 1.52, 2.17, 2.93, 3.61]
	var decs := [0.45, 0.3, 0.22, 0.15, 0.1]
	for k in ratios.size():
		var f: float = f0 * ratios[k]
		add_into(out, ping(out.size() / float(SR), f, f * 0.998, decs[k] * (1.5 if perfect else 1.0)), 0, 1.0 / (k + 1))
	add_into(out, svf(burst(0.03, 0.006, rng), 3000.0, 0.8, 2), 0, 1.2)
	return out

## Golpe que passa: baque surdo.
static func flesh(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := silence(0.25)
	add_into(out, ping(0.2, 120.0, 70.0, 0.05), 0, 1.0)
	add_into(out, svf(burst(0.14, 0.035, rng), 700.0, 0.9, 0), 0, 1.2)
	add_into(out, svf(burst(0.04, 0.008, rng), 1800.0, 0.7, 1), 0, 0.4)
	return out

## Lâmina cortando o ar: ruído em banda que sobe e desce.
static func swoosh(heavy: bool, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var dur := 0.42 if heavy else 0.28
	var b := noise(int(dur * SR), rng)
	var fcs := PackedFloat32Array()
	fcs.resize(b.size())
	var top := 1500.0 if heavy else 2600.0
	for i in b.size():
		var t := float(i) / b.size()
		fcs[i] = 400.0 + top * sin(PI * t)
		b[i] *= pow(sin(PI * t), 2.0)
	return svf(b, 0, 0.35, 1, fcs)

## Aviso de golpe de chefe (combate.md §2: "o golpe tem um som próprio"):
## raspão metálico que sobe, e um tom grave por baixo.
static func telegraph(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var dur := 0.5
	var b := noise(int(dur * SR), rng)
	var fcs := PackedFloat32Array()
	fcs.resize(b.size())
	for i in b.size():
		var t := float(i) / b.size()
		fcs[i] = lerpf(450.0, 1900.0, t * t)
		b[i] *= t * (1.0 - smoothstep(0.9, 1.0, t))
	var out := svf(b, 0, 0.08, 1, fcs)
	add_into(out, ping(dur, 110.0, 130.0, 0.6, 0.15), 0, 0.5)
	return out

## Sacar (lâmina raspando a bainha) e guardar (raspão e baque).
static func draw_blade(sheath: bool, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var dur := 0.38 if not sheath else 0.3
	var b := noise(int(dur * SR), rng)
	for i in b.size():
		var t := float(i) / b.size()
		b[i] *= smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.75, 1.0, t))
	var out := svf(b, 3200.0 if not sheath else 1900.0, 0.1, 1)
	out.append_array(silence(0.4))
	if sheath:
		add_into(out, ping(0.15, 140.0, 90.0, 0.03), int(dur * SR) - 200, 1.5)
	else:
		add_into(out, ping(0.5, 2650.0, 2640.0, 0.18), int(dur * SR) - 400, 0.35)
	return out

## Corpo caindo de armadura.
static func body_fall(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := silence(0.7)
	add_into(out, ping(0.35, 90.0, 55.0, 0.09), 0, 1.0)
	add_into(out, svf(burst(0.3, 0.08, rng), 600.0, 0.9, 0), 0, 1.0)
	add_into(out, armor(seed + 1), int(0.02 * SR), 0.6)
	add_into(out, armor(seed + 2), int(0.16 * SR), 0.4)
	return out

# ------------------------------------------------------------------ céu

## Trovão: estalo (perto) e ronco longo com variação de amplitude.
static func thunder(near: bool, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var dur := 4.5
	var n := int(dur * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var brown := 0.0
	var am := drift(n, 0.18, 0.2, 1.0, rng)
	for i in n:
		brown = (brown + 0.04 * (rng.randf() * 2.0 - 1.0)) / 1.02
		var t := float(i) / SR
		out[i] = brown * am[i] * smoothstep(0.0, 0.15, t) * exp(-t / 1.6)
	out = svf(out, 160.0 if near else 90.0, 0.8, 0)
	if near:
		add_into(out, svf(burst(0.4, 0.07, rng), 2200.0, 1.2, 0), 0, 0.12)
	return out

## Pássaro (dia): duas a quatro notas curtas com trinado.
static func bird(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := silence(0.9)
	var at := 0
	for k in rng.randi_range(2, 4):
		var d := rng.randf_range(0.06, 0.14)
		var f0 := rng.randf_range(2300.0, 3400.0)
		var f1 := f0 * rng.randf_range(0.75, 1.35)
		var b := ping(d, f0, f1, d * 0.6, 0.008)
		for i in b.size():
			b[i] *= 1.0 + 0.3 * sin(TAU * 38.0 * i / SR)
		add_into(out, b, at, 1.0)
		at += int((d + rng.randf_range(0.03, 0.09)) * SR)
	return out

# ------------------------------------------------------------------ ambiente, 2ª leva (M8)

## Fogueira: chiado baixo e estalos secos.
static func fire(sec: float, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(sec * SR) + LOOP_FADE
	var out := svf(noise(n, rng), 500.0, 1.0, 0)
	for i in n:
		out[i] *= 0.25
	for k in int(sec * 9.0):
		var f := rng.randf_range(1200.0, 3600.0)
		add_into(out, svf(burst(0.03, rng.randf_range(0.002, 0.008), rng), f, 0.4, 1), rng.randi_range(0, n - 800), rng.randf_range(0.4, 1.2))
	return make_loop(out)

## Folhas ao vento: chiado agudo em ondas.
static func leaves(sec: float, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(sec * SR) + LOOP_FADE
	var env := drift(n, 0.6, 0.2, 1.0, rng)
	var b := svf(noise(n, rng), 2400.0, 0.9, 2)
	for i in n:
		b[i] *= env[i] * env[i]
	return make_loop(b)

## Sapos (noite, lagoa): coaxos graves em pulsos, dois ou três sapos.
static func frogs(sec: float, seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(sec * SR) + LOOP_FADE
	var out := PackedFloat32Array()
	out.resize(n)
	for f in 3:
		var base := rng.randf_range(180.0, 320.0)
		var t := rng.randf_range(0.0, 1.0)
		while t < sec:
			var pulses := rng.randi_range(2, 5)
			for p in pulses:
				var croak := PackedFloat32Array()
				var d := 0.06
				croak.resize(int(d * SR))
				for i in croak.size():
					var tt := float(i) / SR
					croak[i] = sin(TAU * base * tt + 2.0 * sin(TAU * 30.0 * tt)) * sin(PI * tt / d)
				add_into(out, croak, int((t + p * 0.09) * SR), 0.6 - f * 0.15)
			t += rng.randf_range(1.2, 3.5)
	return make_loop(out)

## Coruja: dois piados graves.
static func owl(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := silence(1.6)
	var f := rng.randf_range(360.0, 420.0)
	add_into(out, ping(0.45, f * 1.05, f, 0.25, 0.08), 0, 0.8)
	add_into(out, ping(0.7, f, f * 0.94, 0.35, 0.1), int(0.6 * SR), 1.0)
	return out

## Corvo: grasnado áspero, duas vezes.
static func crow(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := silence(1.2)
	for k in 2:
		var d := 0.22
		var c := PackedFloat32Array()
		c.resize(int(d * SR))
		var f := rng.randf_range(700.0, 900.0)
		for i in c.size():
			var t := float(i) / SR
			var saw := fmod(t * f * (1.0 - t * 0.6), 1.0) * 2.0 - 1.0
			c[i] = saw * sin(PI * t / d) * (0.6 + 0.4 * rng.randf())
		add_into(out, svf(c, 1400.0, 0.5, 1), int(k * 0.35 * SR), 1.0)
	return out

# ------------------------------------------------------------------ música (roteiro §41: econômica)

## Um período de um acorde em afinação justa (todas as frequências múltiplas de
## f0): o laço é perfeito com poucas amostras. ratios: notas do acorde.
## Timbre de "cordas graves": poucos harmônicos que caem rápido.
static func chord_period(f0: float, ratios: Array) -> PackedFloat32Array:
	var n := int(round(SR / f0))
	var out := PackedFloat32Array()
	out.resize(n)
	var fr := SR / float(n)      # f0 ajustado para caber em n amostras
	for r in ratios:
		for h in 4:
			var amp := 1.0 / pow(h + 1.0, 1.6)
			var k := int(r) * (h + 1)
			for i in n:
				out[i] += sin(TAU * fr * k * i / SR) * amp
	return out

## Corda dedilhada (Karplus-Strong): nota curta de instrumento acústico.
static func pluck(freq: float, seed: int, dur := 2.6) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(dur * SR)
	var p := maxi(2, int(SR / freq))
	var buf := PackedFloat32Array()
	buf.resize(p)
	for i in p:
		buf[i] = rng.randf() * 2.0 - 1.0
	var out := PackedFloat32Array()
	out.resize(n)
	var idx := 0
	for i in n:
		var a := buf[idx]
		var b := buf[(idx + 1) % p]
		var v := 0.4985 * (a + b)
		buf[idx] = v
		out[i] = a
		idx = (idx + 1) % p
	# corpo de madeira e ataque macio
	out = svf(out, 2200.0, 0.9, 0)
	for i in mini(n, 200):
		out[i] *= float(i) / 200.0
	return out

## Nota longa grave (cordas): sobe e desce devagar, com vibrato leve.
static func low_string(freq: float, dur := 5.0) -> PackedFloat32Array:
	var n := int(dur * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / SR
		var f := freq * (1.0 + 0.004 * sin(TAU * 5.0 * t) * smoothstep(0.5, 2.0, t))
		ph += TAU * f / SR
		var env := smoothstep(0.0, 1.6, t) * (1.0 - smoothstep(dur - 2.2, dur, t))
		out[i] = (sin(ph) + 0.4 * sin(2.0 * ph) + 0.18 * sin(3.0 * ph)) * env
	return out

# ------------------------------------------------------------------ música medieval (2ª versão)

## Bordão de sanfona (viela de roda): quintas e oitavas, sem terças, timbre
## rico em harmônicos (zumbido). Um período: f0 pequeno, todas as notas múltiplas.
static func drone_period(f0: float, ratios: Array) -> PackedFloat32Array:
	var n := int(round(SR / f0))
	var out := PackedFloat32Array()
	out.resize(n)
	var fr := SR / float(n)
	for r in ratios:
		for h in 9:
			var amp := 1.0 / (h + 1.0) * (1.25 if h % 2 == 0 else 0.8)
			var k := int(r) * (h + 1)
			if fr * k > SR * 0.45:
				break
			for i in n:
				out[i] += sin(TAU * fr * k * i / SR) * amp
	return out

## Voz masculina distante cantando "a": dente de serra com vibrato, filtrada
## por dois formantes. notes: alturas em Hz, uma por sílaba longa.
static func chant(notes: Array, fifth := true, note_sec := 1.3) -> PackedFloat32Array:
	var n := int((notes.size() * note_sec + 1.5) * SR)
	var raw := PackedFloat32Array()
	raw.resize(n)
	for voice in (2 if fifth else 1):
		var ph := 0.0
		for i in n:
			var t := float(i) / SR
			var idx := mini(int(t / note_sec), notes.size() - 1)
			var f: float = notes[idx] * (1.5 if voice == 1 else 1.0)
			f *= 1.0 + 0.006 * sin(TAU * 5.2 * t + voice)
			ph = fmod(ph + f / SR, 1.0)
			var env := smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(notes.size() * note_sec - 0.2, notes.size() * note_sec + 1.3, t))
			raw[i] += (ph * 2.0 - 1.0) * env * (0.7 if voice == 1 else 1.0)
	var a := svf(raw, 700.0, 0.25, 1)
	var b := svf(raw, 1150.0, 0.3, 1)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = a[i] + b[i] * 0.6
	return svf(out, 2600.0, 0.9, 0)

## Tambor de moldura, grave e distante: duas batidas.
static func frame_drum(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := silence(1.6)
	for k in 2:
		var at := int((k * 0.55) * SR)
		add_into(out, ping(0.6, 95.0, 62.0, 0.16), at, 1.0 - k * 0.35)
		add_into(out, svf(burst(0.12, 0.03, rng), 400.0, 0.8, 0), at, 0.5 - k * 0.15)
	return svf(out, 900.0, 0.9, 0)
