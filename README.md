# llamacpp-spark

llama.cpp (`llama-server`) container for the NVIDIA DGX Spark (GB10, arm64 + CUDA 13),
built automatically on GitHub's native arm64 runners and published to GHCR as:

```
ghcr.io/<your-username>/llamacpp-spark:latest
```

Includes a `deploy/` folder for running unsloth's **Qwen3.6-35B-A3B UD-Q4_K_XL**
on the Spark, but the image is model-agnostic — point it at any GGUF.

## 1. Push this repo to GitHub

Create a new **public** repo named `llamacpp-spark` (public = free arm64 runners;
there's nothing sensitive here — the API key never touches the repo). Then:

```bash
cd llamacpp-spark
git init -b main
git add .
git commit -m "llama.cpp image for DGX Spark (GB10)"
git remote add origin https://github.com/YOUR_GITHUB_USERNAME/llamacpp-spark.git
git push -u origin main
```

The push triggers the Actions workflow. First build takes ~30–60 min (it compiles
llama.cpp's CUDA kernels); later builds reuse the cache. It also rebuilds weekly
(Mondays) so you track llama.cpp master — delete the `schedule:` block in
`.github/workflows/build-push.yml` if you don't want that.

## 2. Make the package public (one-time)

GHCR packages start **private** even in public repos. Easiest fix: on GitHub go to
your profile → Packages → `llamacpp-spark` → Package settings → Change visibility
→ Public. Then the Spark can pull with no login.

(Prefer keeping it private? On the Spark run
`echo <PAT-with-read:packages> | docker login ghcr.io -u YOUR_GITHUB_USERNAME --password-stdin`
before pulling.)

## 3. Install on the DGX Spark

Copy the `deploy/` folder to the Spark (e.g. `scp -r deploy/ spark:~/qwen36/`), then:

```bash
cd ~/qwen36

# Point compose at your image
sed -i 's/YOUR_GITHUB_USERNAME/<your-username>/' docker-compose.yml

# Same API key as your other Qwen containers
cp .env.example .env
nano .env

# Download the model (~20 GB into ./models)
chmod +x download-model.sh
./download-model.sh

# Pull the image from GHCR and start
docker compose up -d
docker compose logs -f
```

## 4. Test

```bash
source .env
curl http://localhost:8081/v1/chat/completions \
  -H "Authorization: Bearer $LLAMA_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"model": "qwen3.6-35b-a3b", "messages": [{"role": "user", "content": "Hello!"}]}'
```

OpenAI-compatible endpoint: `http://<spark-ip>:8081/v1`, model `qwen3.6-35b-a3b`.

## Updating

New image (weekly or after you trigger the workflow manually from the Actions tab):

```bash
docker compose pull && docker compose up -d
```

## Notes

- Sampling flags are unsloth's recommended *thinking mode* defaults (temp 1.0,
  top-p 0.95, top-k 20, min-p 0.0); for coding they suggest temp 0.6. For
  non-thinking/instruct mode use temp 0.7, top-p 0.8, presence-penalty 1.5 and add
  `--chat-template-kwargs '{"enable_thinking":false}'`.
- Context is set to 65,536 tokens; the model supports up to 262,144 — raise
  `--ctx-size` if needed.
- Vision: download `mmproj-F16.gguf` from the same HF repo into `./models` and add
  `--mmproj /models/mmproj-F16.gguf` to the command.
- The image is built with `CMAKE_CUDA_ARCHITECTURES=121a-real` (GB10 only —
  it won't run on other NVIDIA GPUs).
