lspm() (
    cd ~/dev/lspm || return
    cargo run -q -- "$@"
)

lspm-stable() (
    cd ~/dev/lspm-stable || return
    cargo run -q -- "$@"
)
