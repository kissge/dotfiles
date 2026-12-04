# pnpm completion.
# Delegates to `pnpm completion-server`, and adds package.json scripts which
# pnpm 12 (the Rust CLI) no longer completes.

function _pnpm() {
  # Non-option words before the cursor, skipping values of options that take one.
  local -a args
  local i
  for (( i = 2; i < CURRENT; i++ )); do
    case "${words[i]}" in
      --filter|-F|--dir|-C|--workspace-root|--reporter) (( i++ )) ;;
      -*) ;;
      *) args+=( "${words[i]}" ) ;;
    esac
  done

  local -a scripts
  if (( ! $#args )) || [[ $#args -eq 1 && "${args[1]}" == (run|run-script) ]]; then
    __pnpm_scripts
  fi
  if [[ "${args[1]}" == (run|run-script) ]]; then
    (( $#scripts )) && _describe 'script' scripts
    return
  fi

  local -a reply
  reply=( "${(@f)$(COMP_CWORD=$((CURRENT - 1)) COMP_LINE="$BUFFER" COMP_POINT="$CURSOR" SHELL=zsh \
    pnpm completion-server -- "${words[@]}" 2>/dev/null)}" )
  reply=( ${reply:#} )

  local ret=1
  (( $#scripts )) && _describe 'script' scripts && ret=0
  (( $#reply )) && _describe 'command' reply && ret=0
  return ret
}

# Sets `scripts` to "name:command" of the nearest package.json.
function __pnpm_scripts() {
  local dir="$PWD"
  while [[ ! -f "$dir/package.json" ]]; do
    [[ "$dir" == / ]] && return
    dir="${dir:h}"
  done
  (( ${+commands[jq]} )) || return

  local name cmd
  while IFS=$'\t' read -r name cmd; do
    scripts+=( "${name//:/\\:}:$cmd" )
  done < <(jq -r '.scripts // {} | to_entries[] | "\(.key)\t\(.value | gsub("[\t\n]"; " "))"' "$dir/package.json" 2>/dev/null)
}

compdef _pnpm pnpm pn
