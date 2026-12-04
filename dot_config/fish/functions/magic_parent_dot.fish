function magic_parent_dot --description 'Extend a cd parent path with another dot'
    set --local token (commandline --current-token)
    set --local before_cursor (commandline --current-token --cut-at-cursor)
    set --local words (commandline --current-process --tokenize)

    if test "$token" = "$before_cursor"; and test (count $words) -eq 2; and test "$words[1]" = cd; and string match --quiet --regex '^(\.\./)+$' -- "$token"
        commandline --insert '../'
    else
        commandline --insert '.'
    end
end
