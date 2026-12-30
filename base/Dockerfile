ARG BASE_IMAGE
FROM ${BASE_IMAGE}

ARG BASE_IMAGE
LABEL description="Base dev container on ${BASE_IMAGE}"

ENV DEBIAN_FRONTEND=noninteractive

# Debian 11 (bullseye) is EOL: deb.debian.org/security.debian.org no
# longer serve it, and archive.debian.org alone doesn't work either --
# it has no bullseye-security counterpart, so packages baked into this
# base image (libc6, perl-base, gpgv) have dependencies (libc6-dbg,
# perl-base at an exact version) that simply don't exist in the
# archive-only index, downgrade or not. Pinning all three suites to the
# same snapshot.debian.org timestamp is the only source that still has
# a matching bullseye-security snapshot.
ARG BULLSEYE_SNAPSHOT=20260830T191451Z
RUN if [ -f /etc/os-release ] && grep -q '^VERSION_CODENAME=bullseye' /etc/os-release; then \
        printf '%s\n' \
            "deb [check-valid-until=no] http://snapshot.debian.org/archive/debian/${BULLSEYE_SNAPSHOT}/ bullseye main" \
            "deb [check-valid-until=no] http://snapshot.debian.org/archive/debian/${BULLSEYE_SNAPSHOT}/ bullseye-updates main" \
            "deb [check-valid-until=no] http://snapshot.debian.org/archive/debian-security/${BULLSEYE_SNAPSHOT}/ bullseye-security main" \
            > /etc/apt/sources.list; \
    fi

# Recommended packages are skipped to keep the images small, thus everything we rely on has to be listed explicitly.
# The debian images are used directly with their default gcc, while the ubuntu images are just the foundation for the
# compiler images, which bring their own toolchain.
RUN set -eu; \
    . /etc/os-release; \
    TOOLCHAIN_PACKAGES=""; \
    if [ "${ID}" = "debian" ]; then \
        TOOLCHAIN_PACKAGES="build-essential"; \
        # required for -m32
        if [ "$(dpkg --print-architecture)" = "amd64" ]; then \
            TOOLCHAIN_PACKAGES="${TOOLCHAIN_PACKAGES} gcc-multilib g++-multilib"; \
        fi; \
    fi; \
    apt-get update -y; \
    apt-get upgrade -y; \
    apt-get install -y --no-install-recommends \
        ${TOOLCHAIN_PACKAGES} \
        bzip2 \
        ca-certificates \
        ccache \
        curl \
        dirmngr \
        gdb \
        git \
        gpg \
        gpg-agent \
        less \
        libc6-dbg \
        make \
        ninja-build \
        openssh-client \
        openssh-server \
        patch \
        procps \
        python3 \
        python3-pip \
        rsync \
        tzdata \
        unzip \
        valgrind \
        wget \
        xz-utils \
        zip; \
    update-alternatives --install /usr/bin/python python /usr/bin/python3 300; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

# circumvent the insufficient permissions during install in ci scripts
RUN mkdir -p /tmp/pip/.cache \
    && chmod -R a+rwx /tmp/pip

# see: https://stackoverflow.com/a/76469774/4691843
ENV PIP_CACHE_DIR=/tmp/pip/.cache \
    PIP_BREAK_SYSTEM_PACKAGES=1

# ccache is just prepared, but not enabled; that's up to the users of the image (e.g. via CMAKE_CXX_COMPILER_LAUNCHER).
# The cache directory must be writable for arbitrary users, as ci scripts often don't run as root.
# The compiler is identified by its version output, because clang is just a wrapper script, whose content and mtime
# say nothing about the actual compiler.
RUN mkdir -p /var/cache/ccache \
    && chmod a+rwx /var/cache/ccache \
    && printf '%s\n' \
        'cache_dir = /var/cache/ccache' \
        'compiler_check = %compiler% --version' \
        'umask = 000' \
        > /etc/ccache.conf

# we need a fixed CMake version
COPY tools/install-cmake.sh ./
RUN bash ./install-cmake.sh \
  && rm install-cmake.sh
