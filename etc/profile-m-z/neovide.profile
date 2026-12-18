# Firejail profile for neovide
# Description: Simple, no-nonsense, cross-platform GUI for Neovim
# This file is overwritten after every install/update
# Persistent local customizations
include neovide.local
# Persistent global definitions
# added by included profile
#include globals.local

ignore blacklist ${RUNUSER}
ignore no3d
ignore x11 none

noblacklist ${HOME}/.config/neovide
noblacklist ${HOME}/.local/share/neovide

# Redirect
include nvim.profile
