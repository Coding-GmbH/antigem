#!/usr/bin/env bash
# Exercise the exact pinned source on a Linux build host without root or a container.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
source_tree=${DROIDSPACES_SOURCE:-"$root/../Droidspaces-OSS"}
revision=$(sed -n 's/^revision=//p' "$root/scripts/droidspaces/build.sh")
[[ $revision =~ ^[0-9a-f]{40}$ ]]
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
git -C "$source_tree" archive "$revision" src | tar -xf - -C "$work"
cd "$work"
git apply --include='src/*' "$root/scripts/droidspaces/antigem.patch"
cat > test.c <<'C'
#include "droidspaces.h"

int main(void) {
    FILE *f = fopen("sample", "w");
    if (!f) return 1;
    fputs("early\n", f);
    for (int i = 0; i < 5000; ++i) fputs("12345\n", f);
    fputs("late-entry\n", f);
    for (int i = 0; i < 66000; ++i) fputc('x', f);
    fputs("unterminated-tail", f);
    if (fclose(f)) return 1;
    return grep_file("sample", "early") != 1 ||
           grep_file("sample", "late-entry") != 1 ||
           grep_file("sample", "unterminated-tail") != 1 ||
           grep_file("sample", "absent") != 0 ||
           grep_file("missing", "pattern") != -1;
}
C
"${CC:-cc}" -std=gnu99 -I src/include -O2 -ffunction-sections -fdata-sections \
    -Wl,--gc-sections test.c src/core/fs.c -o test-grep
./test-grep
echo "PASS grep_file including matches past 16 KiB and a long final line"
