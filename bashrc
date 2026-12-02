if [[ -r ~/.bashrc ]]; then
    source ~/.bashrc
fi

if [[ -n ${SANDBASH_USER:-} ]]; then
    unalias codex 2>/dev/null || true
    function codex {
        if (( $# == 0 )); then
            command codex resume --all --no-alt-screen --cd "$PWD"
        else
            command codex "$@"
        fi
    }

    sandbash_prompt_path() {
        case "$PWD" in
            /workspace) printf '~/' ;;
            /workspace/*) printf '~/%s' "${PWD#/workspace/}" ;;
            *) printf '%s' "$PWD" ;;
        esac
    }

    PS1='\u@${SANDBASH_PROMPT_PROJECT:-workspace}:$(sandbash_prompt_path) '
fi
