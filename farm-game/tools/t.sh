#!/usr/bin/env bash
# Testes da Fazenda Imperial.
#   tools/t.sh unit              testes de lógica (headless)
#   tools/t.sh e2e <cenário>     boot | park | mg | mgall | travel | travel_far (renderizado, lavapipe)
#   tools/t.sh mg <id>           = e2e mg com FARM_MG=<id>
#   tools/t.sh shots <cenário>   e2e salvando PNGs em $FARM_OUT (padrão build/shots/<cenário>)
#   tools/t.sh export            exporta os APKs "Android" e "Android Teste" (debug)
# Sai com código != 0 se algum teste falhar ou se aparecer SCRIPT ERROR na saída.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
G="${GODOT:-/opt/godot/Godot_v4.4.1-stable_linux.x86_64}"
LOCK=/tmp/fazenda-render.lock
cd "$ROOT"

# Falha se a saída tiver erro de script; senão devolve o código do Godot.
check() {
	local log="$1" code="$2" label="$3"
	if grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" "$log"; then
		echo "$label: ERRO DE SCRIPT na saída do Godot:" >&2
		grep -nE -A4 "SCRIPT ERROR|Parse Error|Failed to load script" "$log" | head -60 >&2
		return 1
	fi
	return "$code"
}

run_unit() {
	local log; log="$(mktemp)"
	timeout 600 "$G" --headless --audio-driver Dummy --path . res://tests/unit.tscn 2>&1 | tee "$log"
	local code=${PIPESTATUS[0]}
	check "$log" "$code" UNIT; code=$?
	rm -f "$log"
	return $code
}

run_e2e() {
	local sc="${1:-boot}"
	local limit=600
	[ "$sc" = mgall ] && limit=2400
	local log; log="$(mktemp)"
	export VK_ICD_FILENAMES="${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json}"
	local t0=$SECONDS
	FARM_E2E="$sc" FARM_TEST=1 FARM_SANDBOX=1 FARM_SAVE="" \
		flock "$LOCK" timeout "$limit" xvfb-run -a -s "-screen 0 1280x720x24" \
		"$G" --path . --audio-driver Dummy --rendering-driver vulkan --rendering-method mobile --resolution 1280x720 \
		res://tests/e2e.tscn 2>&1 | tee "$log"
	local code=${PIPESTATUS[0]}
	echo "(e2e $sc: $((SECONDS - t0))s)"
	if ! grep -q "^E2E $sc" "$log"; then
		echo "E2E $sc: não terminou (código $code)" >&2
		[ "$code" = 0 ] && code=1
	fi
	check "$log" "$code" "E2E $sc"; code=$?
	rm -f "$log"
	return $code
}

cmd="${1:-}"; shift || true
case "$cmd" in
	unit)
		run_unit ;;
	e2e)
		run_e2e "${1:-boot}" ;;
	mg)
		[ -n "${1:-}" ] || { echo "uso: t.sh mg <id>" >&2; exit 2; }
		FARM_MG="$1" run_e2e mg ;;
	shots)
		sc="${1:-boot}"
		export FARM_OUT="${FARM_OUT:-$ROOT/build/shots/$sc}"
		mkdir -p "$FARM_OUT"
		# fotos dentro do projeto não podem ser importadas (iriam parar no APK)
		case "$FARM_OUT" in "$ROOT"/*) touch "$ROOT/build/.gdignore" "$FARM_OUT/.gdignore" 2>/dev/null ;; esac
		[ -n "${2:-}" ] && export FARM_MG="$2"
		run_e2e "$sc"; code=$?
		echo "fotos em $FARM_OUT"
		exit $code ;;
	export)
		mkdir -p build
		log="$(mktemp)"; code=0
		for pair in "Android|build/fazenda-imperial.apk" "Android Teste|build/fazenda-imperial-TESTE.apk"; do
			preset="${pair%%|*}"; out="${pair#*|}"
			rm -f "$out"
			echo "== exportando \"$preset\" -> $out"
			timeout 900 "$G" --headless --path . --export-debug "$preset" "$out" 2>&1 | tee -a "$log"
			if [ ! -s "$out" ]; then echo "export \"$preset\" falhou" >&2; code=1; fi
		done
		check "$log" "$code" EXPORT; code=$?
		rm -f "$log"
		[ $code = 0 ] && ls -la build/*.apk
		exit $code ;;
	*)
		sed -n '2,8p' "$0"; exit 2 ;;
esac
