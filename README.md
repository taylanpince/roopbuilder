# Roop CPU-Only Docker (Multi‑Arch)

A small, shareable Docker image to run **[roop](https://github.com/s0md3v/roop)** on **CPU only** across both Apple Silicon (arm64) and x86_64 (amd64).  
It bundles Ubuntu 24.04, Python 3.10, ONNX Runtime (CPU), and TensorFlow (correct per-arch). Tk is installed so roop’s UI module can be imported even when running headless.

> If you need GPU acceleration on Linux/NVIDIA, open an issue or adapt the Dockerfile to a CUDA base and switch to `onnxruntime-gpu` (not covered here).

---

## TL;DR

```bash
# Build for your current machine
docker build -t roop:cpu .

# Run (CPU, headless), mounting your media folders
docker run --rm -it --shm-size=8g   -v "$PWD/sources:/sources" -v "$PWD/out:/out" roop:cpu   -s /sources/source.jpg -t /sources/target.mp4 -o /out/out.mp4   --execution-provider cpu
```

---

## What’s inside

- **Ubuntu 24.04**
- **Python 3.10** (from deadsnakes)
- **TensorFlow**: `tensorflow-aarch64==2.13.1` on arm64, `tensorflow==2.13.0` on amd64
- **ONNX Runtime (CPU)**: `onnxruntime==1.15.1`
- **OpenCV, NumPy, Pillow, psutil, protobuf, tqdm, opennsfw2, insightface`
- **Tk** (`python3.10-tk` + `customtkinter`) so the import path is satisfied even when running headless
- **ffmpeg** for video I/O

The image is **CPU‑only** for portability and simplicity.

---

## Requirements

- Docker with BuildKit/Buildx (Docker Desktop or Engine 24+ is fine)
- ~8GB shared memory for larger videos (`--shm-size=8g` in `docker run`)
- Enough disk for your media and the image (~2–3GB base)

---

## Build

### Build for your current architecture

```bash
docker build -t roop:cpu .
```

### Build explicitly for Apple Silicon (arm64)

```bash
docker buildx build --platform linux/arm64 -t roop:cpu .
```

### Build explicitly for x86_64 (amd64)

```bash
docker buildx build --platform linux/amd64 -t roop:cpu .
```

### Pin a specific roop commit or tag

The Dockerfile supports a build arg `ROOP_REF`.

```bash
docker build --build-arg ROOP_REF=<tag-or-commit> -t roop:cpu .
```

---

## Run

The image’s entrypoint is `python run.py`, so you pass roop CLI flags directly.

Basic CPU run (headless):  
```bash
docker run --rm -it --shm-size=8g   -v "$PWD/sources:/sources"   -v "$PWD/out:/out"   roop:cpu   -s /sources/source.jpg   -t /sources/target.mp4   -o /out/out.mp4   --execution-provider cpu
```

- `-s` – source face image
- `-t` – target image/video
- `-o` – output path
- `--execution-provider cpu` – force CPU inference

> The container includes Tk so roop can import its UI module. You’re still running headless with `-s/-t/-o`; no window should appear. If a GUI tries to open in CI, use `xvfb-run` or run with a proper X server.

---

## Multi‑arch build & push (optional)

Create (once) and use a buildx builder:

```bash
docker buildx create --use --name roopbuilder || true
```

Build and push a single tag for both architectures:

```bash
docker buildx build --platform linux/amd64,linux/arm64   -t ghcr.io/<you>/roop:cpu -t <your-dockerhub>/roop:cpu   --push .
```

Consumers can then `docker pull <your-registry>/roop:cpu` on any supported arch.

---

## Notes & Tips

- **Performance**: CPU-only is portable but slower. Small/short videos are fine; long 4K clips will be slow.
- **Shared memory**: `--shm-size=8g` avoids crashes in frameworks that use `/dev/shm` (PyTorch/ONNX/OpenCV).
- **Apple Silicon**: macOS can’t pass the M‑series GPU into Linux containers; hence CPU-only.
- **FFmpeg**: already included; no need to install in the host/container separately.

---

## Troubleshooting

**`TclError: no display name and no $DISPLAY`**  
You’re trying to open a GUI in a headless container. Run roop with `-s/-t/-o` (headless) or wrap the command with `xvfb-run`:

```bash
apt-get update && apt-get install -y xvfb  # if you extend the image
xvfb-run -s "-screen 0 1024x768x24" docker run ... roop:cpu <args>
```

**OOM / killed**  
Increase shared memory (`--shm-size=16g`) and consider smaller input resolutions.

**Illegal instruction / CPU feature**  
Use the provided multi‑arch build instructions. Don’t run an amd64 image on arm64 or vice‑versa.

**I need GPU**  
This image is CPU-only. For Linux + NVIDIA, switch to a CUDA base image, install `onnxruntime-gpu`, and run with `--gpus all`. That’s a separate Dockerfile.

---

## Repository Layout

```
.
├── Dockerfile
└── README.md
```

---

## License

MIT (or your choice).
