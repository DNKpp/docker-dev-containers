ARG BASE_IMAGE
FROM ${BASE_IMAGE} AS image

ARG BASE_IMAGE
ARG COMPILER_VERSION
LABEL description="Clang-${COMPILER_VERSION} dev container on ${BASE_IMAGE}"

ENV DEBIAN_FRONTEND=noninteractive

# Recommended packages are skipped, because they include the huge llvm development files. The compiler-rt (e.g. for the
# sanitizers) and the llvm tools (e.g. llvm-symbolizer and llvm-cov) are therefore listed explicitly.
# Clang just needs the libraries of the gcc toolchain, but not the gcc compiler itself.
ARG COMPILER_VERSION
ARG GCC_TOOLCHAIN_VERSION
ARG TARGETPLATFORM
RUN set -eu; \
    MULTILIB_PACKAGES=""; \
    if [ "$TARGETPLATFORM" = "linux/amd64" ]; then \
        MULTILIB_PACKAGES="libc6-dev-i386 lib32gcc-${GCC_TOOLCHAIN_VERSION}-dev lib32stdc++-${GCC_TOOLCHAIN_VERSION}-dev"; \
    fi; \
    apt-get update -y; \
    apt-get install -y --no-install-recommends \
        clang-${COMPILER_VERSION} \
        clang-tools-${COMPILER_VERSION} \
        libclang-rt-${COMPILER_VERSION}-dev \
        llvm-${COMPILER_VERSION} \
        libc++-${COMPILER_VERSION}-dev \
        libc++abi-${COMPILER_VERSION}-dev \
        libstdc++-${GCC_TOOLCHAIN_VERSION}-dev \
        ${MULTILIB_PACKAGES}; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

# Note: --gcc-install-dir requires at least clang-16.
RUN set -eu; \
    if [ "$TARGETPLATFORM" = "linux/amd64" ]; then \
        # clang -m32 doesn't search the x86_64 multiarch directory, where the asm headers are located
        [ -e /usr/include/asm ] || ln -s x86_64-linux-gnu/asm /usr/include/asm; \
    fi; \
    GCC_INSTALL_DIR="/usr/lib/gcc/$(uname -m)-linux-gnu/${GCC_TOOLCHAIN_VERSION}"; \
    test -d "${GCC_INSTALL_DIR}"; \
    TOOLCHAIN_FLAG="--gcc-install-dir=${GCC_INSTALL_DIR}"; \
    printf '#!/bin/sh\nexec /usr/bin/clang-%s %s "$@"\n' "${COMPILER_VERSION}" "${TOOLCHAIN_FLAG}" > /usr/local/bin/clang; \
    printf '#!/bin/sh\nexec /usr/bin/clang++-%s %s "$@"\n' "${COMPILER_VERSION}" "${TOOLCHAIN_FLAG}" > /usr/local/bin/clang++; \
    chmod +x /usr/local/bin/clang /usr/local/bin/clang++

RUN --mount=type=bind,source=tools/install-libcxx-32bit.sh,target=/tmp/install-libcxx-32bit.sh \
    if [ "$TARGETPLATFORM" = "linux/amd64" ]; then \
        bash /tmp/install-libcxx-32bit.sh "${COMPILER_VERSION}"; \
    fi

ENV CC=/usr/local/bin/clang \
    CXX=/usr/local/bin/clang++ \
    CMAKE_GENERATOR=Ninja

# Built by the CI before anything gets published; never part of the published image.
FROM image AS smoke-test
ARG COMPILER_VERSION
COPY tools/smoke-test.sh /tmp/
RUN bash /tmp/smoke-test.sh "${COMPILER_VERSION}"

FROM image
