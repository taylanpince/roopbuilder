# syntax=docker/dockerfile:1.7
FROM ubuntu:24.04

ARG TARGETARCH
ARG ROOP_REF=master
ENV DEBIAN_FRONTEND=noninteractive \
    PIP_NO_CACHE_DIR=1 \
    PYTHONUNBUFFERED=1 \
    VIRTUAL_ENV=/opt/venv \
    PATH=/opt/venv/bin:$PATH

# Base OS deps
RUN apt-get update && apt-get install -y --no-install-recommends \
    software-properties-common gnupg ca-certificates curl git \
    build-essential cmake pkg-config \
    libgl1 libglib2.0-0 \
    ffmpeg xz-utils wget \
 && rm -rf /var/lib/apt/lists/*

# Python 3.10 from deadsnakes
RUN add-apt-repository -y ppa:deadsnakes/ppa \
 && apt-get update && apt-get install -y --no-install-recommends \
    python3.10 python3.10-venv python3.10-dev python3-pip python3.10-tk \
 && rm -rf /var/lib/apt/lists/*

# Virtualenv + build tools
RUN python3.10 -m venv "$VIRTUAL_ENV" \
 && pip install --upgrade pip setuptools wheel cython

# DL frameworks (per-arch TF) + ONNX Runtime CPU
RUN case "$TARGETARCH" in \
      arm64) pip install --no-cache-dir tensorflow-aarch64==2.13.1 ;; \
      amd64) pip install --no-cache-dir tensorflow==2.13.0 ;; \
      *) echo "Unsupported arch: $TARGETARCH" && exit 1 ;; \
    esac \
 && pip install --no-cache-dir onnxruntime==1.15.1

# Roop deps (trimmed to headless; UI import satisfied via customtkinter + python3.10-tk)
RUN pip install --no-cache-dir \
      numpy==1.24.3 \
      opencv-python==4.8.0.74 \
      onnx==1.14.0 \
      insightface==0.7.3 \
      psutil==5.9.5 \
      pillow==10.0.0 \
      protobuf==4.23.4 \
      tqdm==4.65.0 \
      opennsfw2==0.10.2 \
      customtkinter==5.2.0
# If you need GFPGAN (pulls PyTorch), uncomment below. On arm64 this can be slow/spotty.
# RUN pip install --no-cache-dir gfpgan==1.3.8 && \
#     pip install --no-cache-dir --index-url https://download.pytorch.org/whl/cpu torch torchvision torchaudio

WORKDIR /app
# Clone roop; pin a tag/commit via --build-arg ROOP_REF=<tag|commit>
RUN git clone --depth 1 --branch "${ROOP_REF}" https://github.com/s0md3v/roop /app

# Quick import smoke test at build time
RUN python - <<'PY'
import onnxruntime, cv2, customtkinter, insightface, tensorflow as tf
print("OK:", onnxruntime.__version__, cv2.__version__, tf.__version__)
PY

ENTRYPOINT ["python", "run.py"]
