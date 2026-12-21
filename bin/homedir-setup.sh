#!/usr/bin/env bash
set -euo pipefail

set -x

cd ~/

if [[ ! -e .git ]]; then
  if [[ ! -e homedir ]]; then
    git clone https://github.com/johnko/homedir.git
  fi
  if [[ -e homedir/.git ]]; then
    mv homedir/.git ./
  fi
  if [[ -e homedir ]]; then
    rm -fr homedir
  fi
fi

git pull

MY_FILES="
.zshrc
.bash_aliases
.bash_colors
.bash_completion
.bash_exports
.bash_logout
.bash_path
.bash_prompt
.bash_sessions_disable
.bashrc
.gitconfig
.gitignore
.gitmodules
"

for i in $MY_FILES; do
  git checkout $i
done

git submodule init
git submodule sync
git submodule update

git status -s | grep '^ D ' | sed 's/^ D /git checkout /' | bash -x
