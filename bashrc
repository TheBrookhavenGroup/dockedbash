if [[ -r ~/.bashrc ]]; then
    source ~/.bashrc
fi

if [[ -n ${DOCKEDBASH_USER:-} ]]; then
    unalias codex 2>/dev/null || true
    function codex {
        # Docker provides the sandbox for Codex commands.
        local codex_config=(--config 'sandbox_mode="danger-full-access"')
        if (( $# == 0 )); then
            command codex "${codex_config[@]}" resume --all --no-alt-screen --cd "$PWD"
        else
            command codex "${codex_config[@]}" "$@"
        fi
    }

    dockedbash_prompt_path() {
        case "$PWD" in
            /workspace) printf '~/' ;;
            /workspace/*) printf '~/%s' "${PWD#/workspace/}" ;;
            *) printf '%s' "$PWD" ;;
        esac
    }

    PS1='\u@${DOCKEDBASH_PROMPT_PROJECT:-workspace}:$(dockedbash_prompt_path) '
fi
