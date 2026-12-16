# `/analyze` Timing and Timeout Validation

Measurements behind the Flutter client's `ApiConfig.defaultReceiveTimeout` (210 s), recorded for issue #40.

**Result:** 210 s is compatible with the backend limits, so it is unchanged. Every measured request finished within 48 s.

## Test Setup

- **Date and commit:** 2026-12-16, `55df6ca`
- **CPU:** Intel64 Family 6 Model 170, 22 logical cores, Windows 11, Docker Desktop (22 CPUs, about 8 GB memory)
- **VLM:** `moondream:latest` on Ollama 0.40.22, 100% CPU
- **Limits:** `VLM_TIMEOUT_SECONDS=180`, `ANALYSIS_QUEUE_TIMEOUT_SECONDS=5.0`, `MAX_CONCURRENT_ANALYSES=1`
- **Cold:** container recreated and VLM unloaded from Ollama before each request. Model files were already downloaded.
- **Warm:** later requests to the same container. Each upload had unique bytes so that Ollama could not reuse a cached image.

## End-to-End Timings

Client-side seconds, from sending the request to receiving the full response:

| Scenario | Image | Runs | Median | Maximum | Maximum without VLM |
| --- | --- | --- | --- | --- | --- |
| First request after the image build | `bus.jpg` (810×1080) | 1 | 47.1 | 47.1 | 26.0 |
| Cold, `EAGER_LOAD_MODELS=false` | `bus.jpg` | 3 | 30.0 | 31.9 | 17.3 |
| First request, `EAGER_LOAD_MODELS=true` | `bus.jpg` | 3 | 22.1 | 22.5 | 8.3 |
| Warm | `bus.jpg` | 3 | 18.1 | 19.0 | 8.4 |
| Warm | `sign_640x480.png` | 3 | 12.2 | 13.0 | 3.1 |

### VLM reply length

Moondream returned a valid description for `sign_640x480.png`, but an empty or coordinate reply for `bus.jpg`, which the backend rejected. Those short replies make the `bus.jpg` timings slightly too low.

To correct for this, generation speed was measured directly with a working prompt: at most 0.033 s per token, or about 5.2 s for the longest allowed reply (`VLM_MAX_TOKENS=160`). Adding that to the slowest `bus.jpg` request gives about **52 s**, still far below 210 s.

## Queue Behaviour

With one analysis slot and a second, overlapping request:

| Case | Result | Time |
| --- | --- | --- |
| Slot freed within the limit | `200` | 23.6 s total, including 4.2 s waiting |
| Slot still busy | `503 service_busy` | 9.7 s |

The refusal took 9.7 s rather than the configured 5 s. This was measured once and the cause was not investigated, so the calculation below uses the measured value.

## Worst Case Allowed by the Backend

These totals assume that the VLM uses its full 180 s limit, which no request came close to:

| Case | Calculation | Total | Margin to 210 s |
| --- | --- | --- | --- |
| First request after the image build | 26.0 + 180 | 206.0 s | 4.0 s |
| Cold request | 17.3 + 180 | 197.3 s | 12.7 s |
| Warm request after a full queue wait | 9.7 + 8.6 + 180 | 198.4 s | 11.6 s |

A queue wait is not added to a cold start, because the request holding the slot has already loaded the models.

The margin is small only in this extreme case. If `VLM_TIMEOUT_SECONDS` is raised, raise `ApiConfig.defaultReceiveTimeout` by at least as much.

## Effect of `EAGER_LOAD_MODELS=true`

- The first request is about 8 s faster (median 22.1 s instead of 30.0 s).
- Startup until `/health` responds takes longer: 13.0 s instead of 4.2 s.
- It preloads YOLO11n, PaddleOCR and Depth Anything V2, but not the Ollama model, so the first request still includes loading the VLM.

Enabling it is worthwhile for demos and deployments where the first user should not wait longer.

## Limitations

- One machine was tested. A slower CPU will take longer.
- The largest image was 810×1080. The app can send photos up to 4096 px, which may take longer, as may images with more text.
- First-time model downloads are not included and depend on the network.
