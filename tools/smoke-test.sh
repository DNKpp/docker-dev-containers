#!/usr/bin/env bash
# Verifies that the compiler configured through CC/CXX can build and run programs
# for every configuration the image claims to support.
#
# usage: smoke-test.sh <expected-compiler-major-version>
set -euo pipefail

EXPECTED_VERSION="$1"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT

cat > "${WORK_DIR}/test.c" <<'EOF'
#include <errno.h>
#include <stdio.h>

int main(void)
{
    errno = 0;
    if (errno != 0)
    {
        return 1;
    }

    printf("%d-bit\n", (int)(sizeof(void*) * 8));
    return 0;
}
EOF

cat > "${WORK_DIR}/test.cpp" <<'EOF'
#include <cerrno>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

int main()
{
    std::vector<std::string> messages{};
    try
    {
        throw std::runtime_error{"-bit"};
    }
    catch (std::exception const& e)
    {
        messages.emplace_back(e.what());
    }

    std::cout << sizeof(void*) * 8 << messages.at(0) << std::endl;
}
EOF

# usage: check <expected-output> <compiler> <source> [flags...]
check() {
    local expected="$1" compiler="$2" source="$3"
    shift 3

    echo "smoke-test: ${compiler} $* ${source}"
    "${compiler}" "$@" "${WORK_DIR}/${source}" -o "${WORK_DIR}/test"

    local actual
    actual="$("${WORK_DIR}/test")"
    if [ "${actual}" != "${expected}" ]; then
        echo "smoke-test: expected '${expected}', but got '${actual}'" >&2
        exit 1
    fi
}

# Just checks whether the runtimes are available, but doesn't run the program: the ASan of older compilers randomly
# crashes on hosts with a high ASLR entropy.
# usage: check_sanitizers [flags...]
check_sanitizers() {
    echo "smoke-test: ${CXX} $* -fsanitize=address,undefined test.cpp (link only)"
    "${CXX}" "$@" -fsanitize=address,undefined "${WORK_DIR}/test.cpp" -o "${WORK_DIR}/test"
}

IS_CLANG=false
VERSION_MACRO=__GNUC__
if "${CXX}" --version | grep -q clang; then
    IS_CLANG=true
    VERSION_MACRO=__clang_major__
fi

# Older clang versions always report 4.2.1 for -dumpversion, thus ask the preprocessor.
for compiler in "${CC}" "${CXX}"; do
    version="$(echo "${VERSION_MACRO}" | "${compiler}" -E -P -x c - | tr -d '[:space:]')"
    if [ "${version}" != "${EXPECTED_VERSION}" ]; then
        echo "smoke-test: ${compiler} is version ${version}, expected ${EXPECTED_VERSION}" >&2
        exit 1
    fi
done

check "64-bit" "${CC}" test.c
check "64-bit" "${CXX}" test.cpp
if [ "${IS_CLANG}" = true ]; then
    check "64-bit" "${CXX}" test.cpp -stdlib=libc++
fi

# 32-bit is only supported on x86_64
if [ "$(uname -m)" = "x86_64" ]; then
    check "32-bit" "${CC}" test.c -m32
    check "32-bit" "${CXX}" test.cpp -m32
    if [ "${IS_CLANG}" = true ]; then
        check "32-bit" "${CXX}" test.cpp -m32 -stdlib=libc++
    fi

    check_sanitizers
    # Ubuntu's clang-17 packages lack the 32-bit sanitizer runtime.
    if [ "${IS_CLANG}" = false ] || [ "${EXPECTED_VERSION}" != 17 ]; then
        check_sanitizers -m32
    fi
fi

echo "smoke-test: all checks passed"
