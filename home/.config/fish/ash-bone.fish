# Ash and Bone: HUD prompt, welcome screen and syntax colors.
# To go back to the CachyOS look, remove the line that sources this file from config.fish.
status is-interactive; or exit 0
functions -e _pure_prompt_new_line
set -g VIRTUAL_ENV_DISABLE_PROMPT 1

function fish_greeting
    # Ask the terminal directly: $COLUMNS is outdated while a new window is still resizing
    set -l cols (stty size 2>/dev/null | string split ' ')[2]
    test -n "$cols"; or set cols $COLUMNS
    # Skull on the left and moth on the right if there is room, otherwise just the skull, or no art
    set -l logo none
    set -l need 0
    test $cols -ge 68; and set logo ~/.config/fastfetch/art/skull.txt; and set need 68
    set -l bars 18
    if test $cols -ge 99; and test -f ~/.config/fastfetch/art/anim/art.fish
        set need (math "min(107, $cols)")
        test $cols -lt 107; and set bars 12
        __ash_art $cols
        # make room first, then draw the moth and let the readout fill in beside it
        printf '\n%.0s' (seq 15)
        printf '\e[15A\e[1;37m%s\e[0m' $__ash_still
    end
    fastfetch --config ~/.config/fastfetch/ash-bone.jsonc --logo $logo --bar-width $bars
    echo
    test $need -gt 0; and __ash_start $need $cols
end

# Loads the art. In a window narrower than 107 columns the moth moves closer, by up to 8, and the bars get shorter
function __ash_art -a cols
    source ~/.config/fastfetch/art/anim/art.fish
    test $cols -ge 107; and return
    set -l at (math "max(64, $cols - 35)")
    set -g __ash_still (string replace -a '[72G' "[$at"G -- $__ash_still | string collect)
    set -g __ash_moth (string replace -a ';72H' ";$at"H -- $__ash_moth)
end

# ---- moving art. Plays only while a new window waits at its first, empty prompt, then stops for good,
# because the art's place on screen is no longer certain. Turn off: set -U ash_anim off
function __ash_start -a need cols
    test "$ash_anim" = off; and return
    set -l dir ~/.config/fastfetch/art/anim
    test -f $dir/art.fish -a -x $dir/gaze -a -d "$XDG_RUNTIME_DIR"; or return
    # Only a shell opened directly by Konsole starts at the top of an empty window
    set -l tty (tty)
    test "$ASH_GREETED" = "$tty"; and return
    set -gx ASH_GREETED $tty
    set -l parent (string match -rg '^PPid:\s+(\d+)' < /proc/$fish_pid/status)
    test "$(cat /proc/$parent/comm 2>/dev/null)" = konsole; or return
    __ash_art $cols
    set -g __ash_need $need
    set -g __ash_prompts 0
    set -g __ash_on 1
    set -g __ash_state $XDG_RUNTIME_DIR/ash-gaze-$fish_pid
    # The helper sets the pace and finds the pointer (source: gaze.c); it rests after 15 minutes
    set -l beats
    test $need -ge 99; and set beats $__ash_beats
    $dir/gaze $fish_pid $parent $cols $__ash_state $dir $beats </dev/null >/dev/null 2>&1 &
    set -g __ash_ticker $last_pid
    disown $__ash_ticker 2>/dev/null
end
function __ash_stop
    set -q __ash_on; or return
    set -e __ash_on
    kill $__ash_ticker 2>/dev/null
    set -e __ash_skull __ash_moth __ash_beats __ash_still __ash_need __ash_ticker __ash_prompts __ash_state
end
function __ash_beat --on-signal USR1 # must stay defined: an unhandled USR1 would end the shell
    set -q __ash_on; or return
    if test -n "$(commandline)"; or commandline --paging-mode; or commandline --search-mode; or commandline --search-field >/dev/null 2>&1
        __ash_stop
        return
    end
    # Too small: the greeting has wrapped or scrolled
    if test $COLUMNS -lt $__ash_need; or test $LINES -lt 22
        __ash_stop
        return
    end
    set -l s
    set -l m
    read s m <$__ash_state 2>/dev/null; or return
    string match -qr '^[1-9]\d? \d$' -- "$s $m"; or return
    set -l out $__ash_skull[$s]
    test $m -gt 0; and set out $out$__ash_moth[$m]
    printf '\e7\e[1;37m%s\e[0m\e8' $out
end
function __ash_run --on-event fish_preexec
    __ash_stop
end
function __ash_newprompt --on-event fish_prompt
    set -q __ash_on; or return
    set __ash_prompts (math $__ash_prompts + 1)
    test $__ash_prompts -gt 1; and __ash_stop
end
function __ash_clear
    __ash_stop
    commandline -f scrollback-push clear-screen
end
bind ctrl-l __ash_clear

function fish_prompt
    set -l last $status
    set -l ms $CMD_DURATION
    set -l dim (set_color brblack)
    set -l ink (set_color normal)
    set -l bone (set_color --bold brwhite)
    set -l off (set_color normal)
    echo
    echo -n $dim"┌ [ "$bone(prompt_pwd --full-length-dirs 3)$off$dim" ]"
    set -q SSH_TTY; and echo -n " ── "$ink$USER@(prompt_hostname)$dim
    set -q VIRTUAL_ENV; and echo -n " ── "$ink(path basename $VIRTUAL_ENV)$dim
    set -l branch (command git symbolic-ref --short HEAD 2>/dev/null; or command git rev-parse --short HEAD 2>/dev/null)
    if test -n "$branch"
        command git --no-optional-locks diff --quiet HEAD 2>/dev/null; or set branch "$branch*"
        echo -n " ── "$ink$branch$dim
    end
    if test -n "$ms"; and test $ms -ge 3000
        echo -n " ── "(set_color yellow)(math -s1 $ms / 1000)s$dim
    end
    echo
    set -l arrow (set_color --bold brwhite)
    test $last -ne 0; and set arrow (set_color --bold red)
    fish_is_root_user; and set arrow (set_color --bold red)"# "
    echo -n $dim"└ "$arrow"› "$off
end
function fish_right_prompt; end

set -g fish_color_command brwhite
set -g fish_color_param white
set -g fish_color_keyword brwhite --bold
set -g fish_color_quote green
set -g fish_color_redirection cyan
set -g fish_color_end brblack
set -g fish_color_error red
set -g fish_color_comment brblack --italics
set -g fish_color_operator cyan
set -g fish_color_escape yellow
set -g fish_color_autosuggestion brblack
set -g fish_color_valid_path --underline
set -g fish_color_selection --background=brblack
set -g fish_color_search_match --background=brblack
set -g fish_pager_color_prefix brwhite --bold
set -g fish_pager_color_completion white
set -g fish_pager_color_description brblack
set -g fish_pager_color_progress brblack
set -g fish_pager_color_selected_background --background=brblack
