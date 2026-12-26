// Finder launches this executable. Set the game's private home before the
// official template can create user://, logs, or renderer caches.
#include <errno.h>
#include <limits.h>
#include <mach-o/dyld.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static void fail(void) {
    fputs("Unable to start the game in its private temporary directory.\n", stderr);
    exit(EXIT_FAILURE);
}

static void join(char *path, const char *parent, const char *name) {
    int n = snprintf(path, PATH_MAX, "%s/%s", parent, name);
    if (n < 0 || n >= PATH_MAX) {
        fail();
    }
}

static void private_directory(char *path, const char *parent, const char *name) {
    join(path, parent, name);
    if (mkdir(path, 0700) && errno != EEXIST) {
        fail();
    }
    struct stat info;
    if (lstat(path, &info) || !S_ISDIR(info.st_mode) ||
        info.st_uid != geteuid() || (info.st_mode & 0077)) {
        fail(); // Reject symlinks, shared directories and other users' data.
    }
}

int main(void) {
    char executable[PATH_MAX], runtime[PATH_MAX], resources[PATH_MAX], pack[PATH_MAX];
    uint32_t size = sizeof(executable);
    if (_NSGetExecutablePath(executable, &size) || executable[0] != '/') {
        fail();
    }
    *strrchr(executable, '/') = '\0';
    // Both executables live in Contents/MacOS. The stock release player
    // automatically finds the same-named PCK through NSBundle.mainBundle.
    join(runtime, executable, GAME_NAME);
    join(resources, executable, "../Resources");
    join(pack, resources, GAME_NAME ".pck");
    if (access(runtime, X_OK) || access(pack, R_OK)) {
        fail();
    }

    // Darwin's per-user temporary directory works even without a shell or
    // inherited TMPDIR. Never fall back to a shared /tmp or a persistent home.
    char base[PATH_MAX], root[PATH_MAX], home[PATH_MAX], tmp[PATH_MAX];
    size_t len = confstr(_CS_DARWIN_USER_TEMP_DIR, base, sizeof(base));
    if (len < 3 || len > sizeof(base) || base[0] != '/') {
        fail();
    }
    if (base[len - 2] == '/') {
        base[len - 2] = '\0';
    }
    umask(0077);
    private_directory(root, base, "MacAndCheese");
    private_directory(home, root, GAME_DIR);
    private_directory(tmp, home, "tmp");
    char library[PATH_MAX], support[PATH_MAX], data[PATH_MAX];
    private_directory(library, home, "Library");
    private_directory(support, library, "Application Support");
    private_directory(data, support, "Playtest");

    if (strlcat(tmp, "/", PATH_MAX) >= PATH_MAX ||
        setenv("HOME", home, 1) || setenv("TMPDIR", tmp, 1) ||
        setenv("__GODOT_SHELL_ENV_SET", "1", 1) || chdir(home)) {
        fail();
    }
    // Do not forward arbitrary engine switches. execv replaces this process,
    // preserving the Finder launch and leaving no helper running.
    char *args[] = { runtime, NULL };
    execv(runtime, args);
    fail();
}
