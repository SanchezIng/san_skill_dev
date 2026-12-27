#!/bin/sh
# Envoltura del hook PreToolUse: localiza Python y le pasa el JSON del hook por
# stdin (que hereda tal cual). Existe porque el nombre del interprete no es el
# mismo en las maquinas del equipo: en Git Bash sobre Windows suele haber
# `python` y no `python3`, y `settings.json` no sabe elegir.
#
# No basta con que el nombre EXISTA: en Windows `python3` puede ser el alias de
# Microsoft Store, que sale con error y sin decir nada por stdout. Claude Code lee
# eso como «el hook no opina» y la edicion pasaba sin guarda. Por eso cada
# candidato tiene que ejecutar algo antes de fiarse de el (igual que `scripts/py.mjs`).
#
# Si NO hay Python que funcione, la guarda no puede correr — y entonces BLOQUEA en vez de
# dejar pasar. Es la regla que atraviesa todo el kit: una guarda que solo emite
# señal cuando todo va bien no distingue "paso" de "no corrio". El silencio no
# es un estado de exito.

RAIZ="${CLAUDE_PROJECT_DIR:-.}"
GUARDA="$RAIZ/.claude/hooks/secure_guard.py"

# `</dev/null`: la prueba no puede consumir el JSON del hook, que es la entrada de la guarda.
funciona() {
    "$@" -c 'import sys; sys.exit(sys.version_info[0] != 3)' </dev/null >/dev/null 2>&1
}

# Sin comillas a proposito: `py -3` son dos palabras.
for PY in python3 python "py -3"; do
    if funciona $PY; then
        # Sin `exec`: si la guarda revienta, su error no bloquea nada por si solo.
        if SALIDA=$($PY "$GUARDA"); then
            printf '%s' "$SALIDA"
            exit 0
        fi
        printf '%s' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"[secure-coding-guard] BLOQUEADO: la guarda de seguridad ha fallado al ejecutarse, asi que no puede comprobar si la skill obligatoria se invoco. Revisa .claude/hooks/secure_guard.py; mientras tanto, invoca la skill secure-coding-guard a mano antes de tocar codigo."}}'
        exit 0
    fi
done

printf '%s' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"[secure-coding-guard] BLOQUEADO: la guarda de seguridad no pudo ejecutarse porque no hay Python que funcione en el PATH, asi que no puede comprobar si la skill obligatoria se invoco. Instala Python o corrige el PATH; mientras tanto, invoca la skill secure-coding-guard a mano antes de tocar codigo."}}'
exit 0
