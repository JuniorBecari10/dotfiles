lspctl() (
    cd ~/dev/lspctl-old || return
    cargo run -q -- "$@"
)
