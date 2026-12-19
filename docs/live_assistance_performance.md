# Live Assistance Performance, Tuning, and Limitations

End-to-end stage measurements and tuning decisions for VisionAssist **M4 — Live Camera Assistance** (issues #52 and #38).

## 1. Benchmark Environment

- **Date:** 2026-12-19
- **Backend:** `visionassist-backend:phase5` Docker container (`MAX_CONCURRENT_ANALYSES=1`, `ANALYSIS_QUEUE_TIMEOUT_SECONDS=5.0`, `EAGER_LOAD_MODELS=false`, `VLM_ENABLED=true`, `VLM_TIMEOUT_SECONDS=180`)
- **VLM:** Ollama `moondream:latest` on local Windows CPU (`http://host.docker.internal:11434`)
- **Hardware:** Local Windows 11 host (`Intel64 Family 6 Model 170`, 22 logical cores, CPU-only inference)

## 2. Measured End-to-End Stage Timings

Measured sequentially against the running Docker backend over localhost HTTP (with 1 warmup run prior to timed series):

### A. Higher Resolution vs Medium Balanced Resolution (`bus.jpg`)

| Scenario | Dimensions & Payload | Runs | Client E2E (ms) | Object Detection (ms) | OCR (ms) | Depth Est. (ms) | Depth Postproc + Assoc + Fusion (ms) | VLM (ms) | Backend Total (ms) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Original (`bus_orig #1`) | `810×1080`, `215.0 KB` | 1 | `72,568` | `3,245` | `24,044` | `5,186` | `92` | `39,758` | `72,482` |
| Warm (`bus_orig #2–3`) | `810×1080`, `215.0 KB` | 2 | `33,593 – 35,592` | `265 – 518` | `18,257 – 22,523` | `3,260 – 3,488` | `77 – 129` | `9,110 – 11,425` | `33,564 – 35,566` |
| Medium balanced (`bus_med #11–13`) | `480×640`, `102.8 KB` | 3 | `19,083 – 59,764` | `262 – 2,102` | `9,821 – 15,203` | `2,490 – 2,875` | `20 – 33` | `4,840 – 39,466` | `19,055 – 59,707` |

### B. Low-Texture Sign Image (`sign_640x480.png`)

| Scenario | Dimensions & Payload | Runs | Client E2E (ms) | Object Detection (ms) | OCR (ms) | Depth Est. (ms) | VLM (ms) | Backend Total (ms) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Warm (`sign #21–23`) | `640×480`, `3.25 KB` | 3 | `39,027 – 41,672` | `252 – 620` | `4,958 – 6,326` | `2,512 – 2,599` | `31,269 – 32,121` | `39,007 – 41,648` |

### C. Key Takeaways from Stage Telemetry

1. **OCR and VLM dominate CPU latency:** Across warm street scenes, `ocr_ms` (`9.8–22.5 s`) and `vlm_ms` (`4.8–39.8 s`) account for >85% of total analysis time, while YOLO11n (`~250–620 ms` warm), Depth Anything V2 Small (`~2.5–3.5 s`), depth postprocessing (`12–92 ms`), association (`0–25 ms`), and context fusion (`<12 ms`) are comparatively fast.
2. **Resolution scaling directly speeds up OCR and depth:** Downscaling `bus.jpg` from `810×1080` (`215 KB`) to `480×640` (`103 KB`) reduced upload payload by **52%**, cut warm OCR latency by **~46%** (`18.3–22.5 s` → `9.8–15.2 s`), cut depth estimation by **~26%**, and detected the exact same **5 objects** (`bus` + `4 person`).
3. **Local transport vs LAN Wi-Fi:** Localhost upload + JSON decoding adds `~20–86 ms`; over phone Wi-Fi/LAN, keeping periodic frames near `480p` (`CameraQuality.liveBalanced`) prevents multi-megabyte uploads from saturating upload bandwidth and client memory.
4. **Queue saturation and non-blocking health checks:** Under an overlapping request while 1 slot is occupied (`MAX_CONCURRENT_ANALYSES=1`):
   - `GET /health` returned `200` in `4.68 s` (`72.1 ms` when idle), confirming threadpool offloading avoids event-loop lockups.
   - The queued second `/analyze` request failed cleanly with `503 service_busy` and `Retry-After: 5` (`9.92 s` elapsed).
5. **TTS playback characteristics:** Speech synthesis runs asynchronously via `flutter_tts` after `FlutterTtsSpeechGateway` engine initialization (`en-IN` → `en-US` → `en-GB` offline preference) and never blocks frame capture or network state transitions. Pre-emption occurs only on high-priority changes (new near object or altered object composition), while duplicate descriptions are suppressed.

## 3. Applied Frontend Optimizations

1. **Resolution separation (`CameraQuality.liveBalanced`):**
   - `PluginCameraGateway.open(quality: ...)` keeps `ResolutionPreset.veryHigh` for single-shot manual captures (`/camera`) so small printed text remains crisp, while `LiveCameraController` uses `ResolutionPreset.medium` (~`480p`) for periodic live frames.
2. **Tuned sampling interval & runtime overrides (`LiveCaptureConfig`):**
   - Raised `LiveCaptureConfig.defaultCaptureInterval` from `8 s` to **`15 s`**, reducing unnecessary camera sensor wakeups and temp-file churn while a `19–60 s` CPU pipeline runs, while keeping a latest-frame slot ready for immediate handoff once an active upload completes.
   - Configurable at build/run time via `--dart-define=LIVE_CAPTURE_INTERVAL_SECONDS=15` (clamped `>= 3 s`) and `--dart-define=LIVE_CAMERA_QUALITY=liveBalanced`.
3. **Allocation and temp-file leak fixes:**
   - `ImageFileService.prepare` reads the 12-byte magic header with `RandomAccessFile.read(12)` instead of allocating a `Stream` subscription.
   - `PeriodicFrameController.captureNow` and `ImageAcquisitionController.capture` now delete the raw captured temp photo if validation rejects it before creating `ImageInput`.
   - `DioAnalysisRepository.analyzeImage` catches `FileSystemException` across existence/length checks, `MultipartFile.fromFile`, and `DioExceptionType.unknown` upload streams, preserving `RequestCancelledException` when cancelled during shutdown/stop.
4. **Concurrency & resource cleanup:**
   - Single-flight enforcement guarantees at most **1 in-flight `/analyze` request** and **1 retained unconsumed frame** on disk (`takeLatestFrame` / `releaseFrame`).
   - Stopping or closing Live Assistance stops TTS playback, cancels any `CancelToken`, clears retained frame files, cancels periodic/backoff timers, and disposes the `CameraSession`.

## 4. Honest Hardware Limitations & Safety Boundaries

- **Not real-time video understanding:** On CPU-only hardware with `moondream:latest`, frame updates occur every **~19–60+ seconds** (plus optional `5 s` backoff on `503 service_busy`), depending on scene text density and VLM token count.
- **VLM output variability:** Small CPU VLMs such as `moondream:latest` can still occasionally produce sparse or coordinate-shaped replies on clean text signs (observed `'EXIT ROOM 204': [0.32, 0.23, 1.0, 0.43]` on `sign_640x480.png`).
- **Battery, thermal, and mobile constraints:** Keeping the camera preview active while capturing JPEG frames and uploading over Wi-Fi/LAN increases device battery drain and thermal throttling over multi-minute sessions; lower resolution (`liveBalanced`) and `15 s`+ intervals mitigate this but do not eliminate it.
- **Safety disclaimer:** VisionAssist Live Assistance provides **periodic sampled-frame environmental awareness only**. Relative depth values compare regions within one frame and do **not** measure metric distance in meters or feet. Do **not** rely on VisionAssist for obstacle avoidance, drop-off detection, traffic crossing, or certified mobility/navigation.

## 5. Physical-Device & TalkBack Verification (`RISK-003` / Issue #88)

Two hardware-dependent behaviors cannot be conclusively verified in a headless Windows/unit-test environment and remain **pending physical Android verification**:

1. **CameraX `takePicture()` preview smoothness:**
   - Static plugin inspection (`camera_android_camerax-0.7.6+4` `android_camera_camerax.dart` / `ImageCaptureProxyApi.java`) confirms `takePicture()` keeps `Preview` bound rather than pausing preview, and M4 requests `CameraQuality.liveBalanced` (`ResolutionPreset.medium`, ~480p, `enableAudio: false`) every `15 s`.
   - Still, on some `LEGACY` / `LIMITED` Android Camera2 HAL implementations, `ImageCapture.takePicture()` may briefly stall preview frames or trigger 3A re-convergence.
   - `PeriodicFrameController.captureNow()` records `PeriodicFrameState.lastCaptureDurationMs` and logs `visionassist.live_camera` capture timings to measure still-capture overhead on real hardware.
   - If physical-device testing observes visible preview stutters or long capture pauses, escalate to evaluating `startImageStream()` + isolate JPEG encoding.
2. **TalkBack audio-focus interaction (`flutter_tts-4.2.5`):**
   - Static plugin inspection (`FlutterTtsPlugin.kt`) confirms `speak(text, focus: true)` requests `AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK` on `STREAM_MUSIC` and only abandons audio focus on `onDone`, `onStop`, and deprecated `onError(String)` (not `onError(String, Int)` on modern Android).
   - As preventive mitigation, `LiveCaptureConfig` exposes `--dart-define=LIVE_SPEECH_AUDIO_FOCUS=auto|always|never` (default `auto`): `LiveSpeechController` checks `accessibleNavigationProvider` (`PlatformDispatcher.instance.accessibilityFeatures.accessibleNavigation`) and passes `requestAudioFocus: false` for unsolicited live updates while TalkBack is active, while keeping `requestAudioFocus: true` for standard non-TalkBack sessions and manual M3 `Play Description` playback.
3. **5-Minute Physical Android + TalkBack Verification Checklist:**
   - Run Live Assistance for at least 5 minutes on a physical Android device with TalkBack enabled against a warm backend.
   - Observe `visionassist.live_camera` capture durations (`lastCaptureDurationMs`) and inspect the live preview for visible frame stalls during periodic captures.
   - Swipe/navigate between Live Assistance controls with TalkBack while automatic scene updates play; verify TalkBack navigation speech is not repeatedly cut off or ducked, and compare `LIVE_SPEECH_AUDIO_FOCUS=auto` vs `always` if needed.
