if status is-interactive
    set -g fish_greeting
    starship init fish | source
    zoxide init fish | source
    fzf --fish | source
    mise activate fish | source # per-project language versions
    direnv hook fish | source   # per-project environment variables (.envrc)

    alias ls 'eza --icons --group-directories-first'
    alias ll 'eza -l --icons --git --group-directories-first'
    alias cat 'bat --paging=never'
    alias lg lazygit
    alias k kubectl
    alias vim nvim
    alias hx helix
    alias du dust
    alias df duf
    alias update crunchyboy-update
end

# Everything below also applies to scripts run with fish.
set -gx EDITOR nvim
set -q SSH_AUTH_SOCK; or set -gx SSH_AUTH_SOCK $XDG_RUNTIME_DIR/ssh-agent.socket
