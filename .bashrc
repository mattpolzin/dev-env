
# Set XDG variables to stop some programs from using ~/Library/Preferences over ~/.config
export XDG_CONFIG_HOME=~/.config
export XCG_CACHE_HOME=~/.cache
export XDG_DATA_HOME=~/.local/share
export XDG_STATE_HOME=~/.local/state

# output ls and others in color
export CLICOLOR=1
export LSCOLORS=Cxfxcxdxbxegedabagacad

export EDITOR=nvim
export BROWSER=w3m

# set a location to look for a ripgrep config file
export RIPGREP_CONFIG_PATH=~/.config/ripgrep/ripgreprc

# use ripgrep in FZF
export FZF_DEFAULT_COMMAND='rg --files'
export FZF_DEFAULT_OPTS='-m --height 85% --border --preview-window up'

#change input to vi style
set -o vi

function parse_git_branch {
    ref=$(git symbolic-ref HEAD 2> /dev/null) || return
    echo "("${ref#refs/heads/}") "
}
export -f parse_git_branch

shlvl_prompt() {
  if [[ $SHLVL -gt 1 ]]; then
    echo "${SHLVL}"
  fi
}
export -f shlvl_prompt

term_prompt() {
  if [[ $TERM == 'screen' ]]; then
    echo "*"
  fi
}
export -f term_prompt

ncolors=$(tput colors)
shlvl="\$(shlvl_prompt)"
term="\$(term_prompt)"
if [ -n "$ncolors" ] && [ $ncolors -ge 8 ]; then
  normal="$(tput sgr0)"
  red="$(tput setaf 1)"
  green="$(tput setaf 2)"
  yellow="$(tput setaf 3)"

  exit_status_prompt() {
    local code=$1
    if [[ "$code" == '0' ]]; then
      echo ""
    else
      echo " $code"
    fi
  }
  export -f exit_status_prompt

  export PS1="\u:\[${red}\]"'$(exit_status_prompt $?)'" \[${green}\]\w \[${yellow}\]\$(parse_git_branch)\[${normal}\]${shlvl}${term}$ "
else
  export PS1="\u: \$? \w \$(parse_git_branch)${shlvl}${term}$ "
fi

