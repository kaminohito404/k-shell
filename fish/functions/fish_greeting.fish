function fish_greeting
    echo -ne '\x1b[38;5;16m'  # Set colour to primary
    echo '     __ __                _             __    _ __      '
    echo '    / //_/___ _____ ___  (_)___  ____  / /_  (_) /_____ '
    echo '   / ,< / __ `/ __ `__ \/ / __ \/ __ \/ __ \/ / __/ __ \ '
    echo '  / /| / /_/ / / / / / / / / / / /_/ / / / / / /_/ /_/ /'
    echo ' /_/ |_\__,_/_/ /_/ /_/_/_/ /_/\____/_/ /_/_/\__/\____/ '
    set_color normal
    command -v fastfetch &> /dev/null && fastfetch --key-padding-left 5
end
