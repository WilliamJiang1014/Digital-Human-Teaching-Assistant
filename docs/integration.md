# API and integration guide

[Project overview](../README.md) · [Client](../client/lib/main.dart) · [Audio receiver](../speech/signal_server.py) · [Sentence buffer](../speech/text_processor.py)

## Run a local contract check

From this folder's parent directory, run `python3 demo/replay.py` with Python 3.9 or later. It uses temporary loopback ports and no model credentials. The program passes two synthetic recognition fragments through the original input buffer, checks both JSON responses and reads two UTF-8 records from a mock TCP sink. The handoff uses a direct socket in place of the relay. The test ends before speech synthesis.

For a persistent HTTP fixture, start `python3 demo/replay.py --serve`. It binds to loopback on port 8300. In another terminal, run

```sh
curl -s http://127.0.0.1:8300/api/text -H 'Content-Type: application/json' \
  -d '{"question":"遵义会议何时在哪里举行？"}'
```

Both POST routes return the same fixed example regardless of the question. Only the one-shot replay sends TCP records. Stop the fixture with Ctrl+C.

## Contract at each boundary

| Caller | Destination | Payload and behavior |
| --- | --- | --- |
| Flutter chat | POST /api/text | JSON question in, JSON answer out. The client renders Markdown and saves conversations locally. |
| Flutter microphone | SRS /rtc/v1/publish/ | SDP negotiation for WebRTC audio on `live/audio`. |
| Python receiver | SRS /rtc/v1/play/ | Subscribe to the same audio stream. Resample for Vosk. Optional WebRTC VAD helps detect pauses. |
| Speech worker | POST /api/query | Same JSON fields as text mode. The integrated model service can forward each complete sentence over TCP before returning its final HTTP response. |
| Model service | TCP relay → renderer | UTF-8 text with a newline after each sentence. Buffer bytes until a newline arrives. One socket read may contain partial or multiple records. |
| Renderer | SRS via RTMP | Publish synchronized audio and video under `live/video`, or configure an explicit mapping to that stream. |
| Flutter playback | SRS /rtc/v1/play/ | Subscribe to `live/video` via WebRTC. Inspect inbound video statistics in the client. |

Example fixture response

```json
{"status":"success","answer":"[Mock] 会议在贵州遵义举行。时间是一九三五年一月。"}
```

## Integration checklist for the original system

1. Use an isolated development network. Start [SRS](https://github.com/ossrs/srs) with its HTTP API, WebRTC and RTMP-to-WebRTC conversion enabled. The [illustrative SRS configuration](srs.local.conf) assumes a loopback candidate and has not been tested with a running SRS instance. Restrict UDP 8000 to the lab network. For a phone, configure reachable listeners and an ICE candidate. The two stream names must match the publisher and subscriber settings.
2. Start the renderer and retrieval API supplied separately by the team. For a single local session start `python3 relay/relay_server.py` before connecting the renderer and model sender. The prototype broadcasts bytes to other local connections on port 9999. It has no session isolation or authentication. Use synthetic data only.
3. For the speech worker, install `speech/requirements.txt` in an isolated environment. Set `VOSK_MODEL` to an extracted Chinese Vosk model directory. Set `QUERY_URL` to the voice endpoint, `SRS_API` to the SRS HTTP base URL and `STREAM_HOST` to the stream host. Run `python3 speech/signal_server.py`. The RTMP helper in this file only prints a destination. The renderer publishes the actual media.
4. The client folder contains Flutter source and a package manifest. To experiment, create a disposable Android Flutter project with Dart 3.7 or newer in the 3.x series, then copy in the supplied lib directory and pubspec. Add INTERNET, RECORD_AUDIO and ACCESS_NETWORK_STATE permissions. Provide `API_BASE`, `SRS_API` and `STREAM_HOST` through Flutter's `--dart-define` options. Use device-reachable endpoints and configure secure transport. Loopback on a phone points to the phone itself.
5. Check the audio publisher and ASR subscription first. Then inspect one buffered question, one sentence at the receiver, and the outgoing video stream. If audio works but the video panel is blank, compare the actual RTMP publishing name against `live/video` before investigating rendering.

## Scope of the examples

The mobile client, speech processing and relay are adapted from the project archive. Hostnames, paths and branding were changed for portability. The diagrams, fixture and replay were added for this portfolio. Retrieval, model inference, speech synthesis and lip sync are external services. The replay is a functional example and does not measure model or media latency.
