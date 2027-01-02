# Firejail profile for codex
# Description: Lightweight coding agent from OpenAI that runs in your terminal
# This file is overwritten after every install/update
quiet
# Persistent local customizations
include codex.local
# Persistent global definitions
include globals.local

# Note: The config directory can be changed with the "CODEX_HOME" environment
# variable.
noblacklist ${HOME}/.codex

# Add the following lines to codex.local to enable whitelisting in `${HOME}`.
#mkdir ${HOME}/.codex
#whitelist ${HOME}/.codex
#whitelist ${HOME}/.config/git
#whitelist ${HOME}/.gitconfig
#include whitelist-common.inc

# Redirect
include llm-agent-common.profile
