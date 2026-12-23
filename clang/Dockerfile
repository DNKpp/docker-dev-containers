ARG BASE_IMAGE
FROM ${BASE_IMAGE} AS image

ARG BASE_IMAGE
ARG COMPILER_VERSION
LABEL description="Clang-${COMPILER_VERSION} dev container on ${BASE_IMAGE}"

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update -y \
  && apt-get remove -y gcc g++ \
  && apt-get autoremove -y

ARG COMPILER_VERSION
RUN apt-get install -y \
      clang-${COMPILER_VERSION} \
      clang-tools-${COMPILER_VERSION} \
      libc++-${COMPILER_VERSION}-dev \
      libc++abi-${COMPILER_VERSION}-dev

# --gcc-install-dir is supported since clang-16; older versions select the newest installed gcc on their own.
ARG GCC_TOOLCHAIN_VERSION
ARG TARGETPLATFORM
RUN set -eu; \
    apt-get install -y \
        gcc-${GCC_TOOLCHAIN_VERSION} \
        g++-${GCC_TOOLCHAIN_VERSION}; \
    if [ "$TARGETPLATFORM" = "linux/amd64" ]; then \
        apt-get install -y \
            gcc-${GCC_TOOLCHAIN_VERSION}-multilib \
            g++-${GCC_TOOLCHAIN_VERSION}-multilib; \
        # clang -m32 doesn't search the x86_64 multiarch directory, where the asm headers are located
        [ -e /usr/include/asm ] || ln -s x86_64-linux-gnu/asm /usr/include/asm; \
    fi; \
    TOOLCHAIN_FLAG=""; \
    if [ "${COMPILER_VERSION}" -ge 16 ]; then \
        GCC_INSTALL_DIR="/usr/lib/gcc/$(uname -m)-linux-gnu/${GCC_TOOLCHAIN_VERSION}"; \
        test -d "${GCC_INSTALL_DIR}"; \
        TOOLCHAIN_FLAG="--gcc-install-dir=${GCC_INSTALL_DIR}"; \
    fi; \
    printf '#!/bin/sh\nexec /usr/bin/clang-%s %s "$@"\n' "${COMPILER_VERSION}" "${TOOLCHAIN_FLAG}" > /usr/local/bin/clang; \
    printf '#!/bin/sh\nexec /usr/bin/clang++-%s %s "$@"\n' "${COMPILER_VERSION}" "${TOOLCHAIN_FLAG}" > /usr/local/bin/clang++; \
    chmod +x /usr/local/bin/clang /usr/local/bin/clang++

RUN --mount=type=bind,source=tools/install-libcxx-32bit.sh,target=/tmp/install-libcxx-32bit.sh \
    if [ "$TARGETPLATFORM" = "linux/amd64" ]; then \
        bash /tmp/install-libcxx-32bit.sh "${COMPILER_VERSION}"; \
    fi

RUN apt-get clean -y

ENV CC=/usr/local/bin/clang \
    CXX=/usr/local/bin/clang++ \
    CMAKE_GENERATOR=Ninja

# Built by the CI before anything gets published; never part of the published image.
FROM image AS smoke-test
ARG COMPILER_VERSION
COPY tools/smoke-test.sh /tmp/
RUN bash /tmp/smoke-test.sh "${COMPILER_VERSION}"

FROM image
