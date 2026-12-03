# PATH (wie in .bashrc; typeset -U entfernt Duplikate)
typeset -U path
path=(~/.opencode/bin ~/.local/bin ~/.npm-global/bin $path)

# History
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_ignore_space
setopt autocd interactive_comments

# Tippfehler-Korrektur für Befehle: y = ja, n = nein, a = abbrechen, e = bearbeiten
setopt correct
SPROMPT='Meintest du %F{2}%r%f statt %F{1}%R%f? [y/n/a/e] '

# Completion (zsh-completions liegt schon in /usr/share/zsh/site-functions)
eval "$(dircolors -b)"   # LS_COLORS war leer -> Farben für ls und Tab-Menü
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{3}%B── %d ──%b%f'

# Tasten: Pfeil hoch/runter sucht History nach dem schon Getippten
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[3~' delete-char

alias ls='ls --color=auto'
alias grep='grep --color=auto'

# Prompt, 2 Zeilen: benutzer  [Ordner-Icon] ~/ordner  [Branch-Icon] main ●✚  /  ❯ (rot nach Fehler)
# ANSI-Farben -> folgen dem matugen-Theme. Icons als UTF-8-Bytes: \xef\x81\xbc = U+F07C Ordner, \xee\x82\xa0 = U+E0A0 Branch
autoload -Uz vcs_info
zstyle ':vcs_info:*' check-for-changes true
zstyle ':vcs_info:*' unstagedstr ' %F{3}●%f'
zstyle ':vcs_info:*' stagedstr ' %F{2}✚%f'
zstyle ':vcs_info:git:*' formats       $'  %F{5}\xee\x82\xa0 %b%f%u%c'
zstyle ':vcs_info:git:*' actionformats $'  %F{5}\xee\x82\xa0 %b%f %F{1}%a%f%u%c'
setopt prompt_subst

# Vor jedem Befehl: Startzeit merken, Fenstertitel = Befehl
preexec() {
  _cmd_start=$SECONDS _cmd=$1
  print -rn -- $'\e]2;'"$1"$'\a'
}
# Vor jedem Prompt: Dauer (ab 3s), Meldung (ab 30s, wenn das Fenster nicht im Fokus ist), Titel = Ordner
precmd() {
  local rc=$? dur=0 took
  [[ -n $_cmd_start ]] && dur=$(( SECONDS - _cmd_start ))
  unset _cmd_start _prompt_took
  took="$(( dur % 60 ))s"; (( dur >= 60 )) && took="$(( dur / 60 ))m $took"
  (( dur >= 3 )) && _prompt_took="  %F{3}$took%f"
  # shortcut: in tmux ist $PPID der tmux-Server, nicht Alacritty -> meldet dort auch im Fokus
  if (( dur >= 30 )) && [[ $(hyprctl -j activewindow 2>/dev/null) != *"\"pid\": $PPID,"* ]]; then
    if (( rc )); then notify-send -a Terminal "✗ $_cmd" "Fehler ($rc) nach $took"
    else notify-send -a Terminal "✓ $_cmd" "fertig nach $took"; fi
  fi
  print -Pn -- '\e]2;%~\a'
  vcs_info
  print -n -- "$_prompt_gap"; _prompt_gap=$'\n'   # Leerzeile zwischen Befehlen, aber nicht ganz oben
}
PROMPT=$'%B%F{6}%n%f%b  %B%F{4}\xef\x81\xbc %~%f%b${vcs_info_msg_0_}${_prompt_took}\n%(?.%F{2}.%F{1})❯%f '

# Extra-Tools (greifen nur, wenn installiert). ANSI-Farben -> folgen dem matugen-Theme
export BAT_THEME=ansi FZF_DEFAULT_OPTS='--color=16 --layout=reverse --height=40%'
(( $+commands[fzf] )) && source <(fzf --zsh)
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"
(( $+commands[eza] )) && alias ls='eza --icons=auto --group-directories-first' ll='ls -l --git' la='ll -a' tree='ls --tree'
(( $+commands[bat] )) && alias cat='bat --paging=never'

# Begrüßung beim Öffnen von Alacritty, einmal (nicht in verschachtelten Shells)
if (( $+commands[fastfetch] )) && [[ -o interactive && $TERM == alacritty && -z $FASTFETCH_SHOWN ]]; then
  export FASTFETCH_SHOWN=1
  fastfetch; _prompt_gap=$'\n'   # Leerzeile vor dem ersten Prompt
fi

# Plugins (syntax-highlighting muss zuletzt kommen)
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
