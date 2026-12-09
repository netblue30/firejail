/*
 * Copyright (C) 2014-2026 Firejail Authors
 *
 * This file is part of firejail project
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along
 * with this program; if not, write to the Free Software Foundation, Inc.,
 * 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
 */
#include "../include/common.h"
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <sys/stat.h>
//#include <linux/prctl.h>
#include <sys/prctl.h>
#include <sys/wait.h>
#include <signal.h>

// enable debug messages
//#define DEBUG

// checking the file is in the regular executable path or in /usr/lib*
// fname: full path required!!!
static int check_env_path(const char *fname) {
#ifdef DEBUG
	printf("%s:%d: %s: %s\n", __FILE__, __LINE__, __func__, fname);
#endif
	if (strncmp(fname, "/usr/lib", 8) == 0)
		return 0;

	const char *path1 = secure_getenv("PATH");
	if (path1) {
		char *path2 = strdup(path1);
		if (!path2)
			errExit("strdup");

		// use path2 to count the entries
		char *ptr = strtok(path2, ":");
		while (ptr) {
			if (strncmp(fname, ptr, strlen(ptr)) == 0) {
				free(path2);
				printf("Info: fbwrap: full path provided for %s\n", fname);
				return 0;
			}
			ptr = strtok(NULL, ":");
		}
		free(path2);
	}

	return 1;
}

// fname: full path required!!!
static int ok_to_run(const char *fname) {
#ifdef DEBUG
	printf("%s:%d: %s: %s\n", __FILE__, __LINE__, __func__, fname);
#endif
	if (check_env_path(fname))
		return 0;

	struct stat s;
	int rv = stat(fname, &s);
	if (rv == 0 && S_ISREG(s.st_mode) && access(fname, X_OK) == 0)
		return 1;

	return 0;
}

static void usage(void) {
	printf("fbwrap - bwrap replacement for Firejail sandbox.\n"
	       "This program does nothing! It just starts the application\n"
	       "bwrap was supposed to sandbox, without any sandboxing features.\n"
	       "\n"
	       "fbwrap is installed automatically inside Firejail sandbox\n"
	       "replacing the real bwrap. The real bwrap is still available\n"
	       "outside the sandbox.\n\n");
}


int main(int argc, char **argv) {
	assert(argc > 0);
	assert(argv);

	int i;
#ifdef DEBUG
	printf("%s:%d: %s\n", __FILE__, __LINE__, __func__);
#endif
	if (argc == 1) {
		usage();
		return 1;
	}

	if (strcmp(argv[1], "-h") == 0 ||
	    strcmp(argv[1], "-?") == 0 ||
	    strcmp(argv[1], "-v") == 0 ||
	    strcmp(argv[1], "--help") == 0 ||
	    strcmp(argv[1], "--version") == 0) {
		usage();
		return 0;
	}

	int die_with_parent = 0;
	for (i = 1; i < argc; i++) {
#ifdef DEBUG
		printf("%s:%d: %s: %s\n", __FILE__, __LINE__, __func__, argv[i]);
#endif
		if (strcmp(argv[i], "--die-with-parent") == 0)
			die_with_parent = 1;
		if (*argv[i] != '/') // enforcing $(PATH) for our target
			continue;
		if (ok_to_run(argv[i])) {
			fprintf(stderr, "Info: fbwrap: target program found: %s\n", argv[i]);
			break;
		}
	}

	if (i == argc) {
		fprintf(stderr, "Error: fbwrap: target program not found. Please use a full path for your target.\n");
		usage();
		exit(1);
	}

	#define MAX_ARGLIST 64
	char *arglist[MAX_ARGLIST] = {NULL};
	int j;
	for (j = 0; i < argc && j < MAX_ARGLIST; i++, j++)
		arglist[j] = argv[i];
	if (j >= (MAX_ARGLIST - 1)) {
		fprintf(stderr, "Error: fbwrap: too many arguments: argc (%d) >= (%d)\n",
		        argc, MAX_ARGLIST - 1);
		exit(1);
	}

	// Note: Callers that use --die-with-parent expect bwrap and the target
	// to be killed when they exit (see #7303).
	if (die_with_parent && prctl(PR_SET_PDEATHSIG, SIGKILL, 0, 0, 0) == -1)
		errExit("prctl");

	pid_t child = fork();
	if (child == -1)
		errExit("fork");

	if (child == 0) {
		// kill the target if the parent dies
		prctl(PR_SET_PDEATHSIG, SIGKILL, 0, 0, 0);
		assert(arglist[0]);
		execvp(arglist[0], arglist);

		// execvp only returns on failure
		fprintf(stderr, "Error: fbwrap: cannot execute %s: %s\n", arglist[0], strerror(errno));
		_exit(127); // 127: standard "command not found/not executable" status
	}

	// Note: Callers expect bwrap to block until the child exits and to
	// return the child's exit status (see #7081).
	int status;
	while (waitpid(child, &status, 0) == -1) {
		if (errno == EINTR)
			continue;

		errExit("waitpid");
	}
	if (WIFEXITED(status))
		return WEXITSTATUS(status);
	if (WIFSIGNALED(status))
		return 128 + WTERMSIG(status); // 128+signo: shell convention for signal death

	return 1;
}
