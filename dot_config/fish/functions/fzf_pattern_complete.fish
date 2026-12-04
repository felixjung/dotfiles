function fzf_pattern_complete --description 'Complete a trailing ** with recursive fzf search'
    set --local token (commandline --current-token)
    set --local before_cursor (commandline --current-token --cut-at-cursor)
    if test "$token" != "$before_cursor"; or not string match --quiet --regex '\*\*$' -- "$token"
        commandline --function complete
        return
    end

    # Decode shell escaping without evaluating command substitutions or variables.
    set --local prefix ''
    set --local raw_prefix (string replace --regex '\*\*$' '' -- "$token")
    if test -n "$raw_prefix"
        set prefix (string unescape -- "$raw_prefix"); or return
    end
    if string match --quiet '~/*' -- "$raw_prefix"
        set prefix "$HOME/"(string sub --start 3 -- "$prefix")
    else if test "$raw_prefix" = '~'
        set prefix "$HOME/"
    end

    set --local root .
    set --local query ''
    if string match --quiet '*/' -- "$prefix"
        set root "$prefix"
    else if test -n "$prefix"
        set root (path dirname -- "$prefix")
        set query (path basename -- "$prefix")
    end
    # Keep both fd's root and the inserted path from becoming command options.
    if string match --quiet -- '-*' "$root"
        set root "./$root"
    end
    test -d "$root"; or return

    set --local fd_command (command --search fdfind; or command --search fd)
    set --local fd_options
    set --local selection_options --multi
    set --local words (commandline --current-process --tokenize)
    if test "$words[1]" = cd
        set fd_options --type directory
        set selection_options --no-multi
    end

    # Keep paths NUL-delimited until they are escaped for the command line.
    set --local selected ($fd_command $fzf_fd_opts $fd_options --color=always --print0 -- . "$root" |
        _fzf_wrapper $fzf_directory_opts --ansi --read0 --print0 $selection_options \
            --query="$query" --preview='_fzf_preview_file {}' |
        string split0)
    if test (count $selected) -gt 0
        commandline --current-token --replace -- (string escape -- $selected | string join ' ')
    end
    commandline --function repaint
end
