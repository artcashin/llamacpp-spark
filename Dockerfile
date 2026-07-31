# llama.cpp (llama-server) for NVIDIA DGX Spark / GB10 (arm64 + CUDA 13)
#
# The official ghcr.io/ggml-org/llama.cpp CUDA images are x86_64-only,
# so we build from source targeting GB10's compute capability (12.1).

ARG CUDA_VERSION=13.1.1

# ---------- build stage ----------
FROM nvidia/cuda:${CUDA_VERSION}-devel-ubuntu24.04 AS build

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake git ca-certificates curl libcurl4-openssl-dev \
    && rm -rf /var/lib/apt/lists/*

# Without this the linker can't find libcuda.so.1 inside the build container
ENV LD_LIBRARY_PATH=/usr/local/cuda-13/compat

WORKDIR /src
RUN git clone --depth 1 https://github.com/ggml-org/llama.cpp.git .

RUN cmake -B build \
        -DCMAKE_BUILD_TYPE=Release \
        -DGGML_CUDA=ON \
        -DGGML_NATIVE=ON \
        -DLLAMA_CURL=ON \
        -DBUILD_SHARED_LIBS=OFF \
        -DCMAKE_CUDA_ARCHITECTURES=121a-real \
    && cmake --build build --config Release -j"$(nproc)" --target llama-server llama-cli

# ---------- runtime stage ----------
FROM nvidia/cuda:${CUDA_VERSION}-runtime-ubuntu24.04

RUN apt-get update && apt-get install -y --no-install-recommends \
        libgomp1 curl ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && rm -rf /tmp/* /var/tmp/*

COPY --from=build /src/build/bin/llama-server /usr/local/bin/llama-server
COPY --from=build /src/build/bin/llama-cli    /usr/local/bin/llama-cli

ENV LLAMA_ARG_HOST=0.0.0.0

EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=5m --retries=5 \
    CMD curl -f http://localhost:8080/health || exit 1

ENTRYPOINT ["llama-server"]
