ARG BASE_IMAGE
FROM ${BASE_IMAGE} AS image

ARG BASE_IMAGE
ARG COMPILER_VERSION
LABEL description="GCC-${COMPILER_VERSION} dev container on ${BASE_IMAGE}"

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update -y \
  && apt-get remove -y gcc g++ \
  && apt-get autoremove -y

ARG COMPILER_VERSION
RUN apt-get install -y \
        gcc-${COMPILER_VERSION} \
        g++-${COMPILER_VERSION}

ARG TARGETPLATFORM
RUN if [ "$TARGETPLATFORM" = "linux/amd64" ]; then \
        apt-get install -y \
            gcc-${COMPILER_VERSION}-multilib \
            g++-${COMPILER_VERSION}-multilib; \
    fi

RUN update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-${COMPILER_VERSION} 10000 \
                            --slave /usr/bin/g++ g++ /usr/bin/g++-${COMPILER_VERSION} \
    && update-alternatives --install /usr/bin/gcov gcov /usr/bin/gcov-${COMPILER_VERSION} 10000

ARG PACKAGE_LIST
RUN apt-get install -y ${PACKAGE_LIST} \
    && apt-get clean -y

ENV CC=/usr/bin/gcc \
    CXX=/usr/bin/g++ \
    CMAKE_GENERATOR=Ninja

# Built by the CI before anything gets published; never part of the published image.
FROM image AS smoke-test
ARG COMPILER_VERSION
COPY tools/smoke-test.sh /tmp/
RUN bash /tmp/smoke-test.sh "${COMPILER_VERSION}"

FROM image
