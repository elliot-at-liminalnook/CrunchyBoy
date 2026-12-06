[[ -f ~/.bashrc ]] && . ~/.bashrc

# Start the desktop on the first console; other consoles stay plain shells.
if uwsm check may-start; then
    exec uwsm start hyprland.desktop
fi
