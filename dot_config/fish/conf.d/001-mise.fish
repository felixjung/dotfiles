# Homebrew's vendor activation runs later. Activate once here, including in
# noninteractive shells so cd updates both runtime paths and JAVA_HOME.
fish_add_path --path "$HOME/.local/share/go/bin"

set -l mise_bin (command -s mise)
if test -z "$mise_bin"
    # Homebrew's conf.d may not have added its bin directory yet.
    for candidate in /opt/homebrew/bin/mise /home/linuxbrew/.linuxbrew/bin/mise
        if test -x "$candidate"
            set mise_bin "$candidate"
            break
        end
    end
end
if test -n "$mise_bin"
    set -gx MISE_FISH_AUTO_ACTIVATE 0
    "$mise_bin" activate fish | source
end
