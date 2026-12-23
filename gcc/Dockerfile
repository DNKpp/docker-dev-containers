ARG BASE_IMAGE
FROM ${BASE_IMAGE} AS image

ARG BASE_IMAGE
ARG COMPILER_VERSION
LABEL description="GCC-${COMPILER_VERSION} dev container on ${BASE_IMAGE}"

ENV DEBIAN_FRONTEND=noninteractive

ARG COMPILER_VERSION
ARG PACKAGE_LIST
ARG TARGETPLATFORM
RUN set -eu; \
    MULTILIB_PACKAGES=""; \
    if [ "$TARGETPLATFORM" = "linux/amd64" ]; then \
        # these are the relevant parts of g++-multilib, which would also install the unused x32 libraries
        MULTILIB_PACKAGES="libc6-dev-i386 lib32gcc-${COMPILER_VERSION}-dev lib32stdc++-${COMPILER_VERSION}-dev"; \
    fi; \
    apt-get update -y; \
    apt-get install -y --no-install-recommends \
        gcc-${COMPILER_VERSION} \
        g++-${COMPILER_VERSION} \
        ${MULTILIB_PACKAGES} \
        ${PACKAGE_LIST}; \
    if [ "$TARGETPLATFORM" = "linux/amd64" ]; then \
        # gcc -m32 doesn't search the x86_64 multiarch directory, where the asm headers are located
        [ -e /usr/include/asm ] || ln -s x86_64-linux-gnu/asm /usr/include/asm; \
    fi; \
    # gcc-16 is shipped with unstripped compiler binaries on ubuntu:26.04, which wastes several hundred MB
    find /usr/lib/gcc $(ls -d /usr/libexec/gcc 2>/dev/null) -type f \( -name cc1 -o -name cc1plus -o -name lto1 \) \
        -exec strip --strip-unneeded {} + ; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

RUN update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-${COMPILER_VERSION} 10000 \
                            --slave /usr/bin/g++ g++ /usr/bin/g++-${COMPILER_VERSION} \
    && update-alternatives --install /usr/bin/gcov gcov /usr/bin/gcov-${COMPILER_VERSION} 10000

ENV CC=/usr/bin/gcc \
    CXX=/usr/bin/g++ \
    CMAKE_GENERATOR=Ninja

# Built by the CI before anything gets published; never part of the published image.
FROM image AS smoke-test
ARG COMPILER_VERSION
COPY tools/smoke-test.sh /tmp/
RUN bash /tmp/smoke-test.sh "${COMPILER_VERSION}"

FROM image
