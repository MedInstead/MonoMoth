# Frutiger Aero: glossy prompt and welcome screen. The colors come from the Konsole scheme, so they follow the look.
status is-interactive; or exit 0
functions -e _pure_prompt_new_line
set -g VIRTUAL_ENV_DISABLE_PROMPT 1
function fish_greeting
    set -l cols (stty size 2>/dev/null | string split ' ')[2]
    test -n "$cols"; or set cols $COLUMNS
    set -l logo none
    test $cols -ge 78; and test -f ~/.config/fastfetch/art/aero-orb.txt; and set logo ~/.config/fastfetch/art/aero-orb.txt
    if test $logo = none
        fastfetch --config ~/.config/fastfetch/aero.jsonc --logo none
    else
        fastfetch --config ~/.config/fastfetch/aero.jsonc --logo-type file-raw --logo $logo --logo-width 30 --logo-height 15
    end
    echo
end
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
