#!/usr/bin/env zsh
set -efo pipefail

export PATH="$HOME/.local/bin:$PATH"
if [[ "$(type uv)" == "uv not found" ]]; then
  echo "installing uv"
  curl -LsSf https://astral.sh/uv/install.sh | sh

else
  echo "uv already installed"
fi
mkdir -p "$HOME/.uvenv"

# `poe --version` (not `type poe`): a pipx venv outlives a system Python upgrade as a dead shim.
if ! poe --version >/dev/null 2>&1; then
	echo "installing poe"
	pipx uninstall poethepoet >/dev/null 2>&1 || true # a venv left by an older system Python cannot be --force reinstalled
	pipx install poethepoet
	mkdir -p ~/.oh-my-zsh/completions
	poe _zsh_completion >~/.oh-my-zsh/completions/_poe

else
	echo "poe already installed"
fi
