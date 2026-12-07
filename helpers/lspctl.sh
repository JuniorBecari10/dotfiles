lspctl() (
    cd ~/dev/lspctl || return
    cargo run -q -- "$@"
)

lspctl-stable() (
    cd ~/dev/lspctl-stable || return
    cargo run -q -- "$@"
)
