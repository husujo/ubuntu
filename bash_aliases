# enables capslock keypress repeat for additional backspace
[[ "$XDG_SESSION_TYPE" == "x11" ]] && xset r 66

export EDITOR="vim";
export KUBE_EDITOR="vim --wait";

# laptop
alias kboff="sudo meestic -m Disabled"
alias kbon="sudo meestic -m Static MsiBlue"
alias battery="acpitool"
alias gputop="radeontop -b 03:00.0"

# apt 
alias needreboot='[ -f /var/run/reboot-required ] && cat /var/run/reboot-required || echo "No reboot required"'
alias reapt='sudo apt update && sudo apt upgrade && sudo apt autoremove && needreboot'

# misc
alias regrub='sudo update-grub'
alias dusort='du -sch .[!.]* * | sort -h'
alias disk='df -h | grep -E "Use|/$|/home"'
alias swap='swapon --show'
alias psa='ps aux'
alias ram='sudo dmidecode --type memory'
alias wayland='echo "system is running $XDG_SESSION_TYPE"'
alias kernel='uname -r'
alias grepi='grep -i'
alias crash='journalctl -k -b -1 > ~/kernel.log'
alias fzf='fzf --preview="cat {}"'
alias sudo='sudo '
alias v='vim'
alias svim='sudo vim'
alias sshls='ssh-add -l'
alias rmrf="rm -rf"

repeat() { local n=$1 i; shift; for ((i=1; i<=n; i++)); do "$@"; done; }
retry() { local n=$1 d=$2 i; shift 2; for ((i=0; i<n; i++)); do "$@" && return 0; sleep "$d"; done; return 1; }


# use single or double quotes for pasting in multi line, and ctrl x ctrl e for huge input text
llm () {
  local log="/tmp/ai.log"
  local sysprompt="System Prompt: you are invoked from Ubuntu 24 terminal. avoid superfluous newlines."
  local think=false
  local model="qwen3.5:9b" # 6.6GB

  [[ "$*" == "clear" ]] && > "$log" && return
  [[ "$*" == "log" ]] && cat "$log" && return
  [[ "$1" == "think" ]] && think=true && sysprompt= && shift

  local prompt="$*"
  local context="$(cat "$log" 2>/dev/null)"
  local str="$sysprompt Conversation so far: $context User Prompt: $prompt"
  printf 'USER: %s\nAI: ' "$prompt" >> "$log"
  ollama run "$model" --think="$think" --nowordwrap -- "$str" | tee -a "$log"
}

alias rellama="sys restart ollama"

alias pils='pi -r'
alias repi='pi update && pi update --extensions'
alias aiagent="sudo -iu aiagent bash -ic 'pi'"
alias fullpi='pi --tools read,bash,edit,write,grep,find,ls'
airead() {
  local user=u:aiagent target dir acl
  target=$(realpath -- "$1") || return
  [[ $target != "$HOME"/* ]] && echo "target must be in $HOME" >&2 && return 1

  # x on every parent up to and including $HOME
  dir=$target
  while [[ $dir != "$HOME" ]]; do
    dir=$(dirname "$dir")
    setfacl -m $user:x "$dir" || return
  done

  # read access, plus a default ACL if it's a directory
  acl=$user:rX
  [[ -d $target ]] && acl+=,d:$acl
  setfacl -R -m "$acl" "$target"
}

# ip
alias myip='curl -fsS ifconfig.io -4 >> ~/.ips && echo "" >> ~/.ips && cat ~/.ips'
alias localip="hostname -I | awk '{print \$1}'"
alias hostip="ip route | awk '/default/ {print \$3}'"
port () { lsof -i :"$1"; }
localsubnet() {
  ipcalc "$(localip)/24" | awk '/^Network/ {print $2}'
}

# bash
alias rebash='source ~/.profile'
alias bashrc='vim ~/.bashrc'
alias ba='vim ~/.bash_aliases'
alias mine='sudo chown $USER:$USER'

# cd
alias ..='cd ..'
alias cddt='cd ~/Desktop'
alias cddl='cd ~/Downloads'
alias cddoc='cd ~/Documents'
alias cdc='cd ~/code'

# ls
alias ls='ls --color=auto'
alias l='ls'
alias la='ls -a'
alias ll='ls -lhF'
alias lla='ls -lah'
alias lal='ls -lah'

# tmux (remember ctrl+b d)
alias t='tmux'
alias tka='tmux kill-server'
mytmux() { tmux display-message -p '#S' 2>/dev/null; }
tls() { tmux ls -F '#S' 2>/dev/null; }
tmuxfzf() { fzf --exit-0 --preview 'tmux capture-pane -t ={}: -p -e' --preview-window '80%' "$@"; }
tk() {
  local n names=$(printf '%s\n' "$@")
  [ -z "$names" ] && names=$(tls | tmuxfzf --multi --bind 'space:toggle')
  for n in $names; do tmux kill-session -t "=$n"; done
}
tat() {
  local name="${1}"
  [ -z "$name" ] && name=$(tls | tmuxfzf --select-1)
  [ -z "$name" ] && return
  shift
  [ -z "$TMUX" ] && { tmux new -As "$name" "$@"; return; }
  tmux new -ds "$name" "$@" 2>/dev/null
  tmux switch-client -t "=$name"
}
tmux_session_list() {
  local me=$(mytmux) name
  for name in $(tls); do
    [[ "$name" != "$me" ]] && printf '[%-8.8s] ' "$name" && continue
    printf '#[bold][%-8.8s]#[nobold] ' "$name"
  done
}
tmux_click_session() {
  local x=$1
  local index=$((x / 11 + 1))
  local name=$(tls | sed -n "${index}p")
  [[ -z "$name" ]] && return
  tmux switch-client -t "=$name"
  tmux refresh-client -S
}

# git
alias gs='git status'
alias gb='git branch -a'
alias gl='git log'
alias gll='git log --oneline --pretty=custom'
alias glog='git log --oneline --decorate --graph'
alias ghash='git rev-parse --short HEAD'
alias gaa='git add -A'
alias gcm='git commit -m'
alias gcma='git commit --amend --no-edit'
alias gch='git checkout'
alias gsw='git switch'
alias gmain='git fetch -q origin main:main && git switch -d main'
alias gfa='git fetch --all'
alias gspp='git stash && git pull && git stash pop'
alias gpush='git push'
alias gpsh='git push'
alias gpus='git push'
alias gpwl='git push --force-with-lease'
alias gpull='git pull'
alias gpul='git pull'
alias gbb='git-backup-branch'
git-backup-branch() (
    set -eux
    
    timestamp=$(date "+%Y-%m-%dT%H-%M-%S")
    current_branch=$(git rev-parse --abbrev-ref HEAD)
    new_branch="backup/${current_branch}/${timestamp}"

    # Copy the current remote branch to a new branch with '-old' appended
    # Note: This will overwrite the target branch if it already exists
    git fetch origin
    git push origin "refs/remotes/origin/${current_branch}:refs/heads/${new_branch}"
)

ghlatest-appimg() { ghlatest "$1" | grep -i .AppImage; }
ghlatest-deb() { ghlatest "$1" | grep -i $(dpkg --print-architecture).deb; }
ghlatest() {
  local repo=${1#https://github.com/}
  local url="https://api.github.com/repos/$repo/releases/latest"
  curl -fsSL "$url" | jq -r '.assets[].browser_download_url'
}

gpgtar() {
    local name="${1%/}"          # Remove trailing slash if present
    tar cf - "$name" | gpg --symmetric --cipher-algo AES256 -o "${name}.tar.gpg"
}
gpguntar() { gpg --decrypt "$1" | tar xf -; }

# firefox (use built in vertical tabs now)
#FIREFOX_HOME=$HOME/snap/firefox/common/.mozilla/firefox
#FIREFOX_PROFILE=$FIREFOX_HOME/$(cat $FIREFOX_HOME/profiles.ini | sed -n -e 's/^.*Path=//p' | head -n 1)
#FIREFOX_CSS=$FIREFOX_PROFILE/chrome/userChrome.css
#alias firefox-css="mkdir -p $FIREFOX_PROFILE/chrome && touch $FIREFOX_CSS && vim $FIREFOX_CSS"
#: '
#/* about:config => toolkit.legacyUserProfileCustomizations.stylesheets */
#/* hides the native tabs */
##TabsToolbar {
#  visibility: collapse;
#}
#'


# nix
export NIX_HOME="$HOME/.config/nix";
alias nixhome='vim $NIX_HOME/flake.nix'
# alias renix='nix profile add $NIX_HOME && nix flake update --flake $NIX_HOME && nix profile upgrade --all'
# alias renix='nix profile add "path:$NIX_HOME" && nix flake update --flake "path:$NIX_HOME" && nix profile upgrade --all'
alias renix='nix profile add "path:$NIX_HOME" && echo "profile added" && nix flake update --flake "path:$NIX_HOME" && echo "flake updated" && nix profile upgrade --all && echo "profile upgraded"'
alias unnix="nix profile rollback"
alias denix="nix profile wipe-history --older-than 7d && nix store gc"
# export NIX_HOME="$HOME/.config/home-manager/home.nix";
# alias nixhome='vim $NIX_HOME'
# alias renix="nix-channel --update && home-manager switch"
# alias unnix="home-manager switch --rollback"
# alias denix="nix-collect-garbage --delete-old"

# audio/sound/bluetooth
alias sound="gnome-control-center sound"
alias bt="gnome-control-center bluetooth"
alias airplane_mode_off="nmcli radio all on"
alias unblock_bluetooth="rfkill unblock bluetooth"
alias btoff="bluetoothctl power off"
alias bton="airplane_mode_off && unblock_bluetooth && sleep 0.2 && bluetoothctl power on"

wpctl_ls () { wpctl status | grep -A 100 "$1:" | sed '/^[^A-Za-z]*$/q' | grep -E "[0-9]" | sed 's/^....//' | sed 's/\[.*$//'; }
sinks () { wpctl_ls Sinks; }
devices () { wpctl_ls Devices; }
bt_id () { bluetoothctl devices | grep -i $1 | awk '{print $2}'; }
bt_connect () { bton && bluetoothctl connect "$(bt_id $1)" && sleep 0.5; }
device_id () { devices | grep -i $1 | sed -E 's/.*\s([0-9]+)\..*/\1/'; }
sink_id () { sinks | grep -i $1 | sed -E 's/.*\s([0-9]+)\..*/\1/'; }
set_sink () { wpctl set-default "$(sink_id $1)" && sinks | grep -i $1; }
set_profile () { wpctl set-profile "$(device_id $1)" $2; } # wip
speakers () { set_sink ${1-EDIFIER}; }
headphones () { bt_connect ${1-xm4} && set_sink ${1-xm4} && set_profile ${1-xm4} 6; }

alias s="speakers"
alias h="headphones"


# kubectl
alias k='kubectl'
alias kn='kubens'
alias kx='kubectx'
alias kg='kubectl get'
alias kgn='kubectl get nodes'
alias kgd='kubectl get deployments'
alias kgs='kubectl get services'
alias kgp='kubectl get pods'
alias kgpa='kubectl get pods --all-namespaces'
alias kgi='kubectl get ingress'
alias kgr='kubectl get replicaset'
alias kd='kubectl describe'
alias kdp='kubectl describe pod'
alias kdd='kubectl describe deployment'
alias kds='kubectl describe service'
alias kdr='kubectl describe replicaset'
alias ka='kubectl apply -f'
alias ke='kubectl edit'
alias kex='kubectl exec -it'
alias kl='kubectl logs'
alias klf='kubectl logs --follow'
alias kgistio='kubectl get gateway,virtualservice,destinationrule'
alias krrd='kubectl rollout restart deployment'
alias kwp='watch -n 3 kubectl get pods'
alias ktp="kubectl top pods"
alias ktn="kubectl top nodes"
pima() { kubectl describe pod "$1" | grep Image:; }
alias kpf="kubectl port-forward"
alias knc="kubens -c"
ksh () { kubectl exec -it $1 -- sh; }
klog() {
    local pod="$1"
    
    if [ -z "$pod" ]; then
        readarray -t pod_lines < <(kubectl get pods --no-headers)
        pod_line="${pod_lines[0]}"
        
        if [ ${#pod_lines[@]} -gt 1 ]; then
            select pod_line in "${pod_lines[@]}"; do
                break
            done
        fi
        pod=$(echo "$pod_line" | awk '{print $1}')
    fi
    
    echo "$pod"
    kubectl logs --follow "$pod"
}
kcsec () {
    kubectl get csec $1 -o json | jq -r ".data | to_entries[] | \"\(.key)=\(.value | @base64d)\""
}
ksec () {
    kubectl get secret $1 -o json | jq -r ".data | to_entries[] | \"\(.key)=\(.value | @base64d)\""
}


# helm
alias hru="helm repo update"
alias hgv="helm get values"

# ufw shim
ufw() {
  case "$1" in
    ls) shift; command sudo ufw status numbered "$@" ;;
    *)  command sudo ufw "$@" ;;
  esac
}

# systemctl shim
alias sys='systemctl'
alias syslog='journalctl -e -u'
alias resys='sudo systemctl daemon-reload && systemctl --user daemon-reload'
sysu() { systemctl "$@" --user; }
systemctl() {
    local readopt='^(status|show|cat|help|list-|is-|get-)'
    if [[ $1 == ls ]]; then
        shift
        command systemctl list-unit-files --type=service --all "$@"
    elif [[ -z $1 || $1 =~ $readopt || " $* " == *" --user "* ]]; then
        command systemctl "$@"
    else
        sudo systemctl "$@"
    fi
}
source /usr/share/bash-completion/completions/systemctl
complete -F _systemctl sys sysu

# docker shim
if command -v docker >/dev/null 2>&1; then
    alias dockeri='sudo chmod 666 /var/run/docker.sock'
    alias d='docker'
    docker() {
        if [[ "$1" == "img" || "$1" == "i" ]]; then
            shift
            command docker image "$@"
        elif [[ "$1" == "c" ]]; then
            shift
            command docker container "$@"
        elif [[ "$1" == "ls" ]]; then
            command docker container ls -a
            command docker image ls
        else
            command docker "$@"
        fi
    }   
    source <(docker completion bash)
    complete -o default -F __start_docker d
fi

# virsh shim
if command -v virsh >/dev/null 2>&1; then
    alias vm='virsh'
    virsh() {
        if [[ "$1" == "ls" ]]; then
            shift
            command virsh list --all "$@"
        elif [[ "$1" == "on" ]]; then
            shift
            command virsh start "$@" || return
            retry 3 3 virsh running "$1"
        elif [[ "$1" == "off" ]]; then
            shift
            command virsh shutdown "$@"
        elif [[ "$1" == "state" || "$1" == "status" ]]; then
            shift
            command virsh domstate "$@"
        elif [[ "$1" == "addr" ]]; then
            shift
            command virsh domifaddr "$@"
        elif [[ "$1" == "running" ]]; then
            [[ $(command virsh domstate "$2") == running ]]
        elif [[ "$1" == "ip" ]]; then
            command virsh domifaddr "$2" | awk '/ipv4/ {split($4, a, "/"); print a[1]; f=1} END {exit !f}'
        elif [[ "$1" == "ssh" ]]; then
            local name="$2"
            retry 3 3 virsh running "$name" || { echo "$name not running" >&2; return 1; }
            ip=$(retry 3 3 virsh ip "$name") || { echo "$name could not get IP" >&2; return 1; }
            ssh "$name"@"$ip"
        else
            command virsh "$@"
        fi
    }   
    # how to know when need -c qemu:///system?
    # complete -o default -F _virsh vm
    #complete -o default -o bashdefault vm
fi


# doctl
alias docean='doctl' # do not use 'do'
alias doswitch='doctl auth switch --context'
alias droplet='doctl compute droplet'
alias dssh='doctl compute ssh'
alias doks='doctl k cluster'
# doctl kubernetes cluster kubeconfig save <cluster-name> --set-current-context --alias <alias>

# gcloud
alias gcs='gcloud storage'
alias gcp='gcloud'
alias gssh='gcloud compute ssh'


# kubectl completions
if command -v kubectl >/dev/null 2>&1; then
  source <(kubectl completion bash)
  complete -o default -F __start_kubectl k
fi

# flyctl completions
if command -v flyctl >/dev/null 2>&1; then
  source <(flyctl completion bash)
  complete -o default -F __start_flyctl fly
fi



# dev
alias denva="direnv allow ."
alias st="bun start"
alias tf='terraform'
alias nodemodules='find . -name "node_modules" -type d -prune'

64d () { echo $1 | base64 -d && echo ""; }
64e () { printf $1 | base64 -w 0 && echo ""; }

# qpdf --password="$password" --decrypt "$input_pdf" --replace-input


alias xprastart="xpra start :100 --daemon=yes --clipboard=yes --file-transfer=no --open-files=no --open-url=no --printing=no --speaker=disabled --microphone=disabled --av-sync=no --webcam=no --mdns=no 2>&1 | cat"
alias xprastop="XPRA_SOCKET_TIMEOUT=0 xpra stop :100"
alias rexpra='xprastop ; xprastart'


# sudo -u postgres psql -p 54327
# CREATE DATABASE <database>;
# \c <database>
# CREATE USER user1 WITH PASSWORD 'password';
# ALTER USER user1 CREATEDB CREATEROLE SUPERUSER;
# GRANT postgres TO user1;
# GRANT ALL PRIVILEGES ON DATABASE <database> TO user1;
# CREATE SCHEMA <schema>
# GRANT ALL PRIVILEGES ON SCHEMA <schema> TO user1;

# # do we need to grant permissions on schema too?

# timescaledb
# sudo apt install postgresql-17-timescaledb
# echo "shared_preload_libraries = 'timescaledb'" | sudo tee -a /etc/postgresql/17/main/postgresql.conf
# sudo systemctl restart postgresql

# sudo -u postgres psql
# \c <database>
# ALTER EXTENSION timescaledb UPDATE;

# CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

#GIT_PS1_DESCRIBE_STYLE=branch
#ps1_ch='${debian_chroot:+($debian_chroot)}'
#ps1_usr='\[\033[01;32m\]$(u="\u"; ((${#PWD} > 50)) && u=${u:0:1}; echo "$u")\[\033[00m\]'
#ps1_host='\[\033[${HOSTCOLOR}m\]@$(h="\h"; ((${#PWD} > 50)) && h=${h:0:1}; echo "$h")\[\033[00m\]'
#ps1_dir='\[\033[01;34m\]\w\[\033[00m\]'
#ps1_git='$(__git_ps1 ":\[\033[01;38;2;255;255;0m\]%s\[\033[00m\]")'
#PS1="${ps1_ch}${ps1_usr}${ps1_host}:${ps1_dir}${ps1_git}"'\$ '



