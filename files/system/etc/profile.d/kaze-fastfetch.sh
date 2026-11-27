# Kaze OS: enseña el logo y la info del sistema al abrir una terminal
if [[ $- == *i* ]] && [ -z "${KAZE_FF_SHOWN:-}" ] && command -v fastfetch >/dev/null 2>&1; then
    export KAZE_FF_SHOWN=1
    fastfetch
fi
