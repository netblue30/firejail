# Firejail profile for zeditor
# Description: Code editor for software developers
# This file is overwritten after every install/update
# Persistent local customizations
include zeditor.local
# Persistent global definitions
include globals.local

noblacklist ${HOME}/.cache/zed
noblacklist ${HOME}/.config/zed
noblacklist ${HOME}/.local/share/zed

# Allows files commonly used by IDEs
include allow-common-devel.inc

include disable-common.inc
include disable-programs.inc
include disable-xdg.inc

include whitelist-runuser-common.inc

caps.drop all
netfilter
nodvd
nogroups
noinput
nonewprivs
noroot
notv
nou2f
novideo
protocol unix,inet,inet6
seccomp
# Add the next line to your zeditor.local if you do not need 32-bit tools.
#seccomp.block-secondary

private-dev
private-tmp

dbus-user filter
# Needed for the file chooser
dbus-user.talk org.freedesktop.portal.Desktop
# Needed for storing credentials
dbus-user.talk org.freedesktop.secrets
dbus-system none

restrict-namespaces
