#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias ll='ls -alF --color=auto'
alias grep='grep --color=auto'

git_push() {
    git status || return 1

    read -r -p "Commit and push? (y/N) " confirm
    [[ "$confirm" == "y" ]] || return 0

    git add . || return 1

    read -r -p "Commit message: " message
    [[ -n "$message" ]] || {
        echo "Error: commit message cannot be empty."
        return 1
    }

    git commit -m "$message" &&
        git push origin main &&
        echo "==> Push complete"
}

# --- Alias ---
#
alias up="sudo pacman -Syu"
tldrv() {
    tldr "$@" | less -FRX
}
alias src="source ~/.bashrc"

PS1='[\u@\h \W]\$ '
export PATH="$HOME/.local/bin:$PATH"
eval "$(mise activate bash)"
alias tealdeer='tldr'
alias zrok2='$HOME/dotfiles/docker/zrok/zrok.sh'
alias sqld='$HOME/dotfiles/docker/libsql/sqld.sh'

# opencode
export PATH="$HOME/.opencode/bin:$PATH"

# rscode: WebKitGTK's GL compositing fails to create a context in rscode's
# offscreen webview (g_error abort) and paints blank. Cairo rendering fixes both.
export WEBKIT_DISABLE_COMPOSITING_MODE=1

#   --- VTR (View Tree) ---
#   Recursively print files and directories as a tree.
#   @param {string} [dir=.]     - the directory to display
#   @param {number} [max_depth] - maximum recursion depth
#   @returns {void}
vtr() {
    local current_path="${1:-.}"
    local max_depth="${2:-}"

    walk_dir() {
        local current_path="$1"
        local prefix="$2"
        local depth="$3"

        # IF maximum depth has been reached: RETURN
        if [[ -n "$max_depth" ]] && (( depth >= max_depth )); then
            return
        fi

        # entries = get all entries inside current_path (including dotfiles)
        local -a entries=() hidden=() visible=()
        local entry i count connector next_prefix

        shopt -s nullglob dotglob
        entries=("$current_path"/*)
        shopt -u nullglob dotglob

        # SORT entries in a consistent order: dotfiles first, then the rest.
        for entry in "${entries[@]}"; do
            if [[ "${entry##*/}" == .* ]]; then
                hidden+=("$entry")
            else
                visible+=("$entry")
            fi
        done

        if ((${#hidden[@]} > 1)); then
            mapfile -t hidden < <(printf '%s\n' "${hidden[@]}" | sort)
        fi
        if ((${#visible[@]} > 1)); then
            mapfile -t visible < <(printf '%s\n' "${visible[@]}" | sort)
        fi
        entries=("${hidden[@]}" "${visible[@]}")

        # FOR i = 0 TO length(entries) - 1
        count=${#entries[@]}
        for ((i = 0; i < count; i++)); do
            entry="${entries[i]}"

            # is_last?
            if (( i == count - 1 )); then
                connector="└── "
                next_prefix="$prefix    "
            else
                connector="├── "
                next_prefix="$prefix│   "
            fi

            # PRINT prefix + connector + entry.name
            printf '%s%s%s\n' "$prefix" "$connector" "${entry##*/}"

            # IF entry is a directory: walk_dir(entry.path, ...)
            # (skip symlinks so a link cycle cannot recurse forever)
            if [[ -d "$entry" && ! -L "$entry" ]]; then
                walk_dir "$entry" "$next_prefix" "$((depth + 1))"
            fi
        done
    }

    # PRINT root directory name, then walk it.
    local root="${current_path%/}"
    [[ -z "$root" ]] && root="/"
    printf '%s\n' "$root"

    walk_dir "$current_path" "" 0
}

# --- String helpers ---
if [[ -f "$HOME/.local/lib/str.sh" ]]; then
    source "$HOME/.local/lib/str.sh"
fi

# --- Colors ---
# Re-render the palette only when the palette or a template changed;
# apply.sh reloads sway itself.
_color_output="$HOME/.config/color/generated/sway-colors.conf"
_color_src="$(ls -t "$HOME"/.config/color/*.conf "$HOME"/.config/color/templates/* 2>/dev/null | head -n1)"
if [[ -x "$HOME/.config/color/apply.sh" ]] &&
   { [[ ! -e "$_color_output" ]] || [[ "$_color_src" -nt "$_color_output" ]]; }; then
    "$HOME/.config/color/apply.sh"
fi
unset _color_output _color_src

alias sway-reload='SWAYSOCK=$(ls /run/user/1000/sway-ipc.*.sock 2>/dev/null | head -1) swaymsg reload'
