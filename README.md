# ubuntu-setup
commands for setting up a new ubuntu installation with settings, apps and packages

# System Essentials

## swapfile
```
ls /swap.img
sudo swapoff -a && sudo dd if=/dev/zero of=/swap.img bs=1G count=16 # 16GB
sudo chmod 0600 /swap.img && sudo mkswap /swap.img && sudo swapon /swap.img
echo 'vm.swappiness = 20' | sudo tee -a /etc/sysctl.conf
# https://askubuntu.com/questions/103915/how-do-i-configure-swappiness
```

## apt
```
sudo mkdir --parents --mode=0755 /etc/apt/keyrings
sudo apt update && sudo apt upgrade -y
sudo apt install -y vim curl git git-filter-repo ripgrep jq neofetch direnv xclip fzf ipcalc wireguard
```
```
sudo apt install -y libfuse2 timeshift openjdk-8-jdk gnome-tweaks gnome-sushi alacarte dconf-editor synaptic flatpak flameshot
# sudo apt install -y nemo # apt lacking nemo-preview package
# proprietary drivers
sudo ubuntu-drivers install
```

## ufw
```
# sudo ufw limit from 192.168.1.0/24 to any port 22 proto tcp comment 'ssh from home LAN only (rate-limited)'
# sudo ufw allow from 192.168.1.0/24 to any port 80,443 proto tcp comment 'web from home LAN only'
# sudo ufw allow from 192.168.1.0/24 to any port 25565 proto tcp comment 'minecraft java, LAN only'
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw enable
```

## global dotfiles
```
# helper
addline() { grep -qF "$1" "$2" || echo "$1" | sudo tee -a "$2"; }

# global bashrc: set system ps1 host coloring (brown)
addline "export HOSTCOLOR='01;38;2;119;72;40'" "/etc/bash.bashrc"

# global inputrc: ctrl+backspace to delete word, case insensitive tab completion
addline '"\C-H":"\C-W"' "/etc/inputrc"
addline 'set completion-ignore-case On' "/etc/inputrc"

URL="https://raw.githubusercontent.com/husujo/ubuntu/main"
sudo curl -fsSLo /etc/vim/vimrc.local "$URL/vimrc.local"
sudo curl -fsSLo /etc/tmux.conf "$URL/tmux.conf"

sudo git config --system push.autoSetupRemote true
sudo git config --system core.editor "vim"
sudo git config --system pretty.custom '%C(auto)%h%d %s %Cgreen%ar %Cblue%an'
# maybe just for AI VMs
#sudo git config --system url."git@github.com:".insteadOf "https://github.com/"

# Custom executable commands
files=$(curl -fsSL "https://api.github.com/repos/husujo/ubuntu/contents/bin?ref=main")
urls=$(jq -r '.[].download_url' <<< "$files")
for url in $urls; do sudo curl -fsSL -O --output-dir /usr/local/bin "$url"; done
sudo chmod +x /usr/local/bin/*
```

# User configuration

## home directory setup
```
mkdir -p ~/.local/bin ~/code
touch ~/.ssh/config
```
```
mkdir -p ~/.config/autostart
cp /var/lib/snapd/desktop/applications/firefox_firefox.desktop ~/.config/autostart/
cp /usr/share/applications/org.gnome.Terminal.desktop ~/.config/autostart/
mkdir -p ~/.config/fontconfig
touch ~/.config/fontconfig/fonts.conf
# mkdir -p ~/.local/share/themes
# mkdir -p ~/.theme
mkdir -p ~/Games
rmdir ~/Templates
rmdir ~/Public
echo "snap" > .hidden

touch ~/.ssh/id_ed25519
chmod 600 ~/.ssh/id_ed25519
# copy private key from 1password to ^
```

## user gnome settings and extensions
```
curl -sL "https://raw.githubusercontent.com/husujo/ubuntu/main/gnome-settings.sh?v=1" | bash
```

## local dotfiles
```
# helper
addline() { grep -qF "$1" "$2" || echo "$1" >> "$2"; }

addline 'eval "$(direnv hook bash)"' "$HOME/.bashrc"


# vscodium keybindings (curl failed to write to output, folder not exist)
curl -fsSLo ~/.config/VSCodium/User/keybindings.json "https://raw.githubusercontent.com/husujo/ubuntu/main/vscodium-keybindings.json?v=1"

# Bash Aliases
curl -sLo ~/.bash_aliases "https://raw.githubusercontent.com/husujo/ubuntu/main/bash_aliases?v=1"
```

# AI
```
# adjust ollama defaults
sudo tee /etc/systemd/system/ollama.service.d/override.conf >/dev/null <<'EOF'
[Service]
Environment="OLLAMA_CONTEXT_LENGTH=65536"
#prevent downloading additional models
#ReadOnlyPaths=/usr/share/ollama/.ollama/models
EOF

# nginx proxy ollama readonly api
# touch /etc/nginx/conf.d/ollama.conf

sudo apt install -y bubblewrap socat

sudo adduser --disabled-password --gecos "" aiagent

# setup ssh access (ssh localhost -> localhost, so tmux can linger in aiagent if you want)
sudo -iu aiagent sh -c 'umask 077; mkdir -p ~/.ssh; touch ~/.ssh/authorized_keys'

# add your pub key. run from any user who wants ssh access to aiagent
[ -f ~/.ssh/id_ed25519.pub ] && sudo tee -a /home/aiagent/.ssh/authorized_keys < ~/.ssh/id_ed25519.pub >/dev/null

# install pi
sudo -iu aiagent bash -lc 'curl -fsSL "https://raw.githubusercontent.com/husujo/ubuntu/main/setup-pi.sh?v=1" | bash'
```

# Syncthing
```
sudo curl -L -o /etc/apt/keyrings/syncthing-archive-keyring.gpg https://syncthing.net/release-key.gpg
echo "deb [signed-by=/etc/apt/keyrings/syncthing-archive-keyring.gpg] https://apt.syncthing.net/ syncthing stable-v2" | sudo tee /etc/apt/sources.list.d/syncthing.list
printf "Package: *\nPin: origin apt.syncthing.net\nPin-Priority: 990\n" | sudo tee /etc/apt/preferences.d/syncthing.pref
sudo apt update && sudo apt install -y syncthing
systemctl --user enable syncthing.service
systemctl --user restart syncthing.service
sudo ufw allow syncthing
```

# Apps

## 1password
```
# Add the key for the 1Password apt repository:
curl -sS https://downloads.1password.com/linux/keys/1password.asc | sudo gpg --dearmor --output /usr/share/keyrings/1password-archive-keyring.gpg
# Add the 1Password apt repository:
echo 'deb [arch=amd64 signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/amd64 stable main' | sudo tee /etc/apt/sources.list.d/1password.list
# Add the debsig-verify policy:
sudo mkdir -p /etc/debsig/policies/AC2D62742012EA22/
curl -sS https://downloads.1password.com/linux/debian/debsig/1password.pol | sudo tee /etc/debsig/policies/AC2D62742012EA22/1password.pol
sudo mkdir -p /usr/share/debsig/keyrings/AC2D62742012EA22
curl -sS https://downloads.1password.com/linux/keys/1password.asc | sudo gpg --dearmor --output /usr/share/debsig/keyrings/AC2D62742012EA22/debsig.gpg
sudo apt update && sudo apt install -y 1password
```

## flatpak
```
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install -y flathub com.github.tchx84.Flatseal
flatpak install -y flathub com.mattjakeman.ExtensionManager
flatpak install -y flathub net.nokyan.Resources
flatpak install -y flathub com.system76.Popsicle
flatpak install -y flathub com.yubico.yubioath
```
```
flatpak install -y flathub net.ankiweb.Anki
flatpak install -y flathub com.usebottles.bottles
flatpak install -y flathub com.freerdp.FreeRDP # for winboat
flatpak install -y flathub net.lutris.Lutris
flatpak install -y flathub com.jeffser.Alpaca
flatpak install -y flathub org.torproject.torbrowser-launcher
flatpak install -y flathub org.freedesktop.Piper
flatpak install -y flathub org.gnome.baobab # disk usage analyzer
flatpak install -y flathub io.github.swordpuffin.rewaita # gnome color customizer
flatpak install -y flathub org.qbittorrent.qBittorrent
flatpak install -y flathub org.prismlauncher.PrismLauncher
flatpak install -y flathub io.github.quodlibet.QuodLibet
```

## snaps
```
sudo snap install chromium
sudo snap install slack
sudo snap install code --classic
sudo snap install dbeaver-ce
sudo snap install vlc
sudo snap install discord
sudo snap install steam # issues
sudo snap install todoist
```
```
sudo snap install rclone
sudo snap install yt-dlp
sudo snap install gimp
sudo snap install godot-4
sudo snap install blender --classic
sudo snap install foliate
# sudo snap install yubioath-desktop # old
sudo snap install libreoffice
sudo snap install visualboyadvance-m
sudo snap install desmume-emulator
sudo snap install codium --classic
sudo snap install google-cloud-cli --classic
# echo "source /snap/google-cloud-cli/current/completion.bash.inc" >> ~/.bashrc

# sudo snap install simplescreenrecorder
# sudo snap install anki-woodrow # old version

# this doesnt work for winboat
sudo snap install docker # instructions - https://snapcraft.io/docker
# sudo addgroup --system docker
# sudo adduser $USER docker (insecure)
# newgrp docker

# sudo snap install 0ad
# sudo snap install 1password
```

## nordvpn
```
# sh <(curl -sSf https://downloads.nordcdn.com/apps/linux/install.sh)
sudo usermod -aG nordvpn $USER
# sudo reboot
```

## protonvpn
```
# https://protonvpn.com/support/official-linux-vpn-ubuntu/
# below instructions for v1.0.10

wget https://repo.protonvpn.com/debian/dists/stable/main/binary-all/protonvpn-stable-release_1.0.10_all.deb
echo "c8a9fffb4ebdd63db08ce7f11c9b0ac394064ae6a210feb9ab63a0f7d8d060a7 protonvpn-stable-release_1.0.10_all.deb" | sha256sum --check -
sudo dpkg -i ./protonvpn-stable-release_1.0.10_all.deb && sudo apt update

sudo apt install -y proton-vpn-gnome-desktop proton-vpn-cli
```

## openvpn3
```
# https://community.openvpn.net/Pages/OpenVPN3Linux
curl -sSfL https://packages.openvpn.net/packages-repo.gpg | sudo tee /etc/apt/keyrings/openvpn.asc
echo "deb [signed-by=/etc/apt/keyrings/openvpn.asc] https://packages.openvpn.net/openvpn3/debian $(lsb_release -cs 2>/dev/null) main" | sudo tee -a /etc/apt/sources.list.d/openvpn3.list
sudo apt update && sudo apt install -y openvpn3
```

# Dev

## docker
```
# try the snap (nix doesn't work)
sudo apt install gnupg lsb-release
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt update && sudo apt install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin uidmap docker-ce-rootless-extras
# sudo usermod -aG docker $USER (insecure!)

# to stop docker from requiring network at boot
# sudo systemctl disable NetworkManager-wait-online.service

# don't add the user to the docker group, use rootless mode instead!
# setup rootless mode as well:
# dockerd-rootless-setuptool.sh install
# you can run both root and rootless docker at the same time. root docker has better network performance, so i think winboat is better off there. but rootless docker is better for local dev. shouldn't need to 
# sudo docker is root docker, docker is rootless docker. you can see with docker context ls
```

## nginx
```
# install and disable until you are ready
sudo apt install nginx
sudo systemctl disable --now nginx
sudo rm /etc/nginx/sites-enabled/*
```

## postgres (deprecated)
(local db dev should be spun up with a nix flake and sidecar process or docker, not system-installed constantly running psq cluster.)
```
wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | sudo apt-key add -
sudo sh -c 'echo "deb http://apt.postgresql.org/pub/repos/apt/ $(lsb_release -cs)-pgdg main" >> /etc/apt/sources.list.d/pgdg.list'
sudo apt update && sudo apt install -y postgresql postgresql-contrib postgresql-17-pgvector postgresql-17-timescaledb
```

## app install scripts
```
curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs | sh
curl --proto '=https' --tlsv1.2 -fsSL https://bun.com/install | bash
curl --proto '=https' --tlsv1.2 -fsSL https://astral.sh/uv/install.sh | sh

curl --proto '=https' --tlsv1.2 -fsSL https://fly.io/install.sh | sh
curl --proto '=https' --tlsv1.2 -fsSL https://tailscale.com/install.sh | sh
curl --proto '=https' --tlsv1.2 -fsSL https://ollama.com/install.sh | sh
curl --proto '=https' --tlsv1.2 -fsSL https://xpra.org/get-xpra.sh | bash

curl --proto '=https' --tlsv1.2 -fsSL https://pi.dev/install.sh | sh
curl --proto '=https' --tlsv1.2 -fsSL https://microclaw.ai/install.sh | bash
curl --proto '=https' --tlsv1.2 -fsSL https://claude.ai/install.sh | bash
curl --proto '=https' --tlsv1.2 -fsSL https://chatgpt.com/codex/install.sh | sh
```

## cursor
```
curl -fsSL https://downloads.cursor.com/keys/anysphere.asc | gpg --dearmor | sudo tee /etc/apt/keyrings/cursor.gpg > /dev/null
echo "deb [arch=amd64,arm64 signed-by=/etc/apt/keyrings/cursor.gpg] https://downloads.cursor.com/aptrepo stable main" | sudo tee /etc/apt/sources.list.d/cursor.list > /dev/null
sudo apt update && sudo apt install -y cursor
```

## Nix package manager
```
# prep nix config
mkdir -p ~/.config/nix
echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf

# Copy flake.nix into ~/.config/nix/flake.nix (untested)
touch ~/.config/nix/flake.nix
URL="https://raw.githubusercontent.com/husujo/ubuntu/main"
sudo curl -fsSLo ~/.config/nix/flake.nix "$URL/flake.nix"
```
```
# install nix package manager
sh <(curl -L https://nixos.org/nix/install) --daemon
# check that the direnv hook is at the end of the bashrc (can I paste this whole code block?)
cat ~/.bashrc
```

## QEMU KVM
```
sudo apt install -y qemu-kvm libvirt-daemon-system virtinst virt-manager bridge-utils
sudo usermod -aG libvirt,kvm $USER
newgrp libvirt

# TODO VM creation?

# vm auto shutdown
# sudo sed -i 's/^#ON_SHUTDOWN=shutdown/ON_SHUTDOWN=shutdown/' /etc/default/libvirt-guests

sudo ufw allow in on virbr0 comment 'trust VM bridge (DHCP, DNS, nginx->ollama)'
sudo ufw route allow in on virbr0 comment 'VM -> internet forwarding'
sudo ufw route allow out on virbr0 comment 'VM -> internet forwarding (return path)'
```

# Optional

## SSH
```
sudo apt install -y openssh-server
```

## MSI keyboard backlight
```
sudo apt install -y git build-essential libudev-dev acpitool
git clone https://github.com/Koromix/rygel.git && cd rygel
./bootstrap.sh && ./felix -pFast meestic && cd
sudo cp ~/rygel/bin/Fast/meestic /bin/
rm -r ~/rygel
# sudo meestic -m Disabled
# sudo meestic -m Static MsiBlue
```

## flatpak options if snap fails
```
flatpak install flathub com.google.Chrome
flatpak install flathub com.discordapp.Discord
flatpak install flathub com.visualstudio.code
flatpak install flathub com.slack.Slack
flatpak install flathub io.dbeaver.DBeaverCommunity
flatpak install flathub us.zoom.Zoom

flatpak install https://downloads.1password.com/linux/flatpak/1Password.flatpakref
flatpak install flathub com.valvesoftware.Steam
flatpak install flathub net.ankiweb.Anki
flatpak install flathub org.DolphinEmu.dolphin-emu
flatpak install flathub org.gimp.GIMP
flatpak install flathub org.blender.Blender
flatpak install flathub org.godotengine.Godot
flatpak install flathub com.vba_m.visualboyadvance-m
flatpak install flathub org.desmume.DeSmuME
flatpak install flathub nz.mega.MEGAsync
flatpak install flathub io.github.yairm210.unciv
flatpak install flathub org.freeciv.gtk322
```

