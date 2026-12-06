if status is-interactive
    set -g fish_greeting
    starship init fish | source
    zoxide init fish | source
    fzf --fish | source
    mise activate fish | source # per-project language versions

    alias ls 'eza --icons --group-directories-first'
    alias ll 'eza -l --icons --git --group-directories-first'
    alias cat 'bat --paging=never'
    alias lg lazygit
    alias k kubectl
end
