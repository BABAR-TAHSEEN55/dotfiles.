
#!/usr/bin/bash

wmctrl -s 0
sleep 1
arise &

wmctrl -s 1
sleep 1
flatpak run md.obsidian.Obsidian &

wmctrl -s 2
sleep 1
kitty &

# Optional extra apps:
# wmctrl -s 3
# sleep 1
# flatpak run com.discordapp.Discord &
