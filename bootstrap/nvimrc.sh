#!/bin/bash

rc_install()
{
    local nvim_dir="$HOME/.config/nvim"

    # symlink the whole config dir, so vim.pack's lockfile lives in the repo
    echo -n "Symlinking neovim config dir: "
    if [ "$(readlink "$nvim_dir")" = "$RC_FILES_DIR/nvim" ]; then
        echo "Skip"
    else
        # migrate from the old init.vim -> rcfiles/nvimrc symlink
        if [ "$(readlink "$nvim_dir/init.vim")" = "$RC_FILES_DIR/nvimrc" ]; then
            rm "$nvim_dir/init.vim"
            rmdir "$nvim_dir" 2>/dev/null
        fi
        if [ -e "$nvim_dir" ]; then
            echo "Skip ($nvim_dir exists, move it aside first)"
            return
        fi
        mkdir -p "$HOME/.config"
        ln -s "$RC_FILES_DIR/nvim" "$nvim_dir"
        echo "Done"
    fi

    # vim.pack installs plugins from nvim-pack-lock.json on first start
    echo -n "Installing neovim plugins: "
    nvim --headless +qa
    echo "Done"

    if ! python3 -c 'import pynvim' 2>/dev/null; then
        echo "Note: UltiSnips needs pynvim in neovim: sudo dnf install python3-neovim"
    fi
    if ! command -v rg >/dev/null; then
        echo "Note: ,z fuzzy file finding in neovim needs ripgrep: sudo dnf install ripgrep"
    fi
}
