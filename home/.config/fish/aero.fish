# Frutiger Aero: glossy prompt and welcome screen. The colors come from the Konsole scheme, so they follow the look.
status is-interactive; or exit 0
functions -e _pure_prompt_new_line
set -g VIRTUAL_ENV_DISABLE_PROMPT 1
function aquarium --description 'Fill the terminal with fish: they follow the mouse, a click feeds them, any key leaves'
    ~/.config/fastfetch/art/aquarium/aquarium
end
function fish_greeting
    # Ask the terminal directly: $COLUMNS is outdated while a new window is still resizing
    set -l cols (stty size 2>/dev/null | string split ' ')[2]
    test -n "$cols"; or set cols $COLUMNS
    set -l wide 0
    test $cols -ge 80; and set wide 32
    test $cols -ge 92; and set wide 42
    set -l tank ~/.config/fastfetch/art/aquarium/aquarium
    if test $wide -eq 0; or not test -x $tank
        fastfetch --config ~/.config/fastfetch/aero.jsonc --logo none
        echo
        return
    end
    $tank --still $wide 15 | fastfetch --config ~/.config/fastfetch/aero.jsonc --logo-type file-raw --logo - --logo-width $wide --logo-height 15
    echo
    __aero_start $wide $cols
end

# ---- the living tank. The fish swim only while a new window waits at its first, empty prompt, then freeze for good,
# because the tank's place on screen is no longer certain. Turn off: set -U aero_anim off
function __aero_start -a wide cols
    test "$aero_anim" = off; and return
    set -l dir ~/.config/fastfetch/art/aquarium
    test -d "$XDG_RUNTIME_DIR"; or return
    # Only a shell opened directly by Konsole starts at the top of an empty window
    set -l tty (tty)
    test "$AERO_GREETED" = "$tty"; and return
    set -gx AERO_GREETED $tty
    set -l parent (string match -rg '^PPid:\s+(\d+)' < /proc/$fish_pid/status)
    test "$(cat /proc/$parent/comm 2>/dev/null)" = konsole; or return
    set -g __aero_need (math $wide + 38)
    set -g __aero_prompts 0
    set -g __aero_on 1
    set -g __aero_frame $XDG_RUNTIME_DIR/aero-tank-$fish_pid
    # The helper draws the pictures and finds the pointer (source: aquarium.c); it rests after 15 minutes
    $dir/aquarium $fish_pid $parent $cols $__aero_frame $dir $wide 15 2 3 </dev/null >/dev/null 2>&1 &
    set -g __aero_ticker $last_pid
    disown $__aero_ticker 2>/dev/null
end
function __aero_stop
    set -q __aero_on; or return
    set -e __aero_on
    kill $__aero_ticker 2>/dev/null
    set -e __aero_need __aero_ticker __aero_prompts __aero_frame
end
function __aero_beat --on-signal USR1 # must stay defined: an unhandled USR1 would end the shell
    set -q __aero_on; or return
    if test -n "$(commandline)"; or commandline --paging-mode; or commandline --search-mode; or commandline --search-field >/dev/null 2>&1
        __aero_stop
        return
    end
    # Too small: the greeting has wrapped or scrolled
    if test $COLUMNS -lt $__aero_need; or test $LINES -lt 20
        __aero_stop
        return
    end
    set -l f
    read -z f <$__aero_frame 2>/dev/null; or test -n "$f"; or return
    printf '\e7%s\e8' $f
end
function __aero_run --on-event fish_preexec
    __aero_stop
end
function __aero_newprompt --on-event fish_prompt
    set -q __aero_on; or return
    set __aero_prompts (math $__aero_prompts + 1)
    test $__aero_prompts -gt 1; and __aero_stop
end
function __aero_clear
    __aero_stop
    commandline -f scrollback-push clear-screen
end
bind ctrl-l __aero_clear
function __aero_time -a ms
    test $ms -ge 2000; or return
    set -l s (math -s0 $ms / 1000)
    test $s -ge 60; and echo -n (math -s0 $s / 60)"m "(math $s % 60)"s"; or echo -n $s"s"
end
function fish_prompt
    set -l ok $status
    set -l took (__aero_time $CMD_DURATION)
    set -l git (fish_git_prompt '%s' 2>/dev/null)
    set_color -b blue brwhite; echo -n ' ◢ '; set_color normal; set_color blue; echo -n ''
    set_color normal; set_color --bold; echo -n ' '(prompt_pwd)' '
    set_color normal
    test -n "$VIRTUAL_ENV"; and set_color cyan; and echo -n '('(path basename $VIRTUAL_ENV)') '
    test -n "$git"; and set_color cyan; and echo -n " $git "
    test -n "$took"; and set_color brblack; and echo -n "$took "
    echo
    test $ok -eq 0; and set_color blue; or set_color red
    echo -n '❯ '; set_color normal
end
function fish_right_prompt
end
set -g fish_color_command blue --bold
set -g fish_color_param normal
set -g fish_color_quote green
set -g fish_color_error red
set -g fish_color_comment brblack
set -g fish_color_operator cyan
set -g fish_color_autosuggestion brblack
set -g fish_color_valid_path --underline
set -g fish_color_search_match --background=blue
