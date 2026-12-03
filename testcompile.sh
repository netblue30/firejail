#!/bin/sh
# This file is part of Firejail project
# Copyright (C) 2014-2026 Firejail Authors
# License GPL v2

# A simple script testing all compile-time config options.

# shellcheck source=config.sh

output=/tmp/testcompile-output.tmp
result=/tmp/testcompile-result.tmp
total_errors=0

testconfigure() {
	msg="$1"
	shift

	printf '%s...' "$msg" >> "$result"
	make distclean

	(
		set -x
		./configure "$@" || cat config.log
	) 2>&1 | tee -a "$output"

	errors="$(grep -E -c '(WARNING|ERROR)' "$output")"
	printf '%s\n' "$errors"
	if test "$errors" -gt "$total_errors"; then
		total_errors="$errors"
		printf 'TESTING ERROR - %s\n' "$msg"
		echo " FAIL configure" >> "$result"
	fi
}

testmake() {
	msg="$1"
	shift

	(
		set -x
		make -j "$(nproc)" -Orecurse "$@"
	) 2>&1 | tee -a "$output"

	errors="$(grep -E -c -i 'error:' "$output")"
	printf '%s\n' "$errors"
	if test "$errors" -gt "$total_errors"; then
		total_errors="$errors"
		printf 'TESTING ERROR - %s\n' "$msg"
		echo " FAIL make" >> "$result"
	else
		echo " OK" >> "$result"
	fi
}

: > "$output"
: > "$result"

msg='default'
testconfigure "$msg" --enable-fatal-warnings &&
testmake "$msg"

msg='disable dbus proxy configuration'
testconfigure "$msg" --enable-fatal-warnings --disable-dbusproxy &&
testmake "$msg"

msg='enable chroot configuration'
testconfigure "$msg" --enable-fatal-warnings --enable-chroot &&
testmake "$msg"

msg='disable user namespace configuration'
testconfigure "$msg" --enable-fatal-warnings --disable-userns &&
testmake "$msg"

msg='disable network namespace configuration'
testconfigure "$msg" --enable-fatal-warnings --disable-network &&
testmake "$msg"

msg='disable X11 support'
testconfigure "$msg" --enable-fatal-warnings --disable-x11 &&
testmake "$msg"

# TODO: Warning on gcc 15/16 on ubuntu-26.04:
#
#     ../../src/firejail/x11.c:41:14: error: ‘extract_setting’ defined but not used [-Werror=unused-function]
msg='enable X11 legacy support'
testconfigure "$msg" --enable-x11-legacy &&
testmake "$msg"

msg='enable selinux'
testconfigure "$msg" --enable-fatal-warnings --enable-selinux &&
testmake "$msg"

msg='disable file transfer'
testconfigure "$msg" --enable-fatal-warnings --disable-file-transfer &&
testmake "$msg"

msg='enable apparmor'
testconfigure "$msg" --enable-fatal-warnings --enable-apparmor &&
testmake "$msg"

msg='enable --ip=dhcp'
testconfigure "$msg" --enable-fatal-warnings --enable-ip-dhcp &&
testmake "$msg"

msg='disable landlock'
testconfigure "$msg" --enable-fatal-warnings --disable-landlock &&
testmake "$msg"

msg='disable output logging'
testconfigure "$msg" --enable-fatal-warnings --disable-output &&
testmake "$msg"

msg='enable-only-syscfg-profiles'
testconfigure "$msg" --enable-fatal-warnings --enable-only-syscfg-profiles &&
testmake "$msg"

msg='enable force nonewprivs'
testconfigure "$msg" --enable-fatal-warnings --enable-force-nonewprivs &&
testmake "$msg"

echo "cleanup" >> "$result"
make distclean

echo "*******************************************"
echo "All fine!!!" >> "$result"
cat "$result"
echo "*******************************************"
echo

grep -a TESTING "$result" && ! grep -a -q "TESTING ERROR" "$result"
