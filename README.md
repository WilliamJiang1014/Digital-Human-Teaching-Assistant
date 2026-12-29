# Real-Time AI Teaching Assistant with a Digital Avatar

**Zhengyan Jiang · Project Lead**  
Tongji University · Team of three · March 2024 – June 2025

Students can type a history question and check the sources behind the answer, or ask it aloud and watch a digital instructor respond on their phone. We built the app for history education.

I led the team, built the Flutter app, Python speech service and TCP relay, and coordinated the integration of our campus AI services with a public media server. I tested the full conversation on a phone, from microphone input to synchronized video playback.

`Flutter` `Dart` `Python` `WebRTC` `SRS` `Vosk` `FAISS` `Ollama` `TCP`

[My contributions](#my-contributions) · [System architecture](#system-architecture) · [Local demo](#run-the-local-demo)

![English mobile views showing a history question, a cited answer and a live video call](docs/mobile.png)

*English recreation of the original Mandarin interface with an abridged answer.*

<details>
<summary>View frames from the phone recording at 00:10, 00:14 and 00:26</summary>

<p><img src="docs/demo-10.jpg" width="31%" alt="Question sent"> <img src="docs/demo-14.jpg" width="31%" alt="Answer with sources"> <img src="docs/demo-26.jpg" width="31%" alt="Video playback"></p>

</details>

## My contributions

| Area | What I built |
| --- | --- |
| [Mobile app](client/lib/main.dart) | I built the text and video interfaces in Flutter and Dart, with separate WebRTC connections for publishing microphone audio and playing the instructor’s response. |
| [Speech recognition](speech/signal_server.py) | I combined Vosk speech recognition with voice activity detection (VAD) to identify pauses in Mandarin speech. |
| [Question buffering](speech/text_processor.py) | I developed a buffer that combines short fragments and a text processing pipeline that corrects misrecognized historical terms. |
| [TCP relay](relay/relay_server.py) | I wrote a relay that forwards text from the language model to the avatar renderer as the answer takes shape. |
| System integration | I coordinated the integration of services across campus and public networks, standardized API contracts and stream names, and diagnosed playback issues using WebRTC connection statistics. |

## Video chat on a phone

<img align="left" src="docs/video-chat.gif" width="256" alt="The avatar appears in the connected video player and begins speaking.">

**From connection to playback**

In this eight-second clip, the digital instructor appears in the video panel and begins speaking. The student can mute the microphone or reconnect without leaving the call.

The red panel shows the incoming bitrate, frame rate, packet loss and network round-trip time. I added these readings to help distinguish a poor connection from a missing video stream.

*Silent excerpt from the original phone recording, 00:22.8–00:30.8.*

<br clear="left">

## System architecture

The mobile client uses two paths. Text chat retrieves a written answer with references. Voice chat sends microphone audio through SRS, a media server, and receives the avatar’s voice and video over WebRTC.

![Voice and video flow from the microphone through speech recognition, retrieval, the TCP relay and avatar rendering back to the Flutter player. Text chat uses a separate HTTP route.](docs/architecture.svg)

## Reducing conversational delay

**When is the question complete?** A student might pause halfway through a historical name. Sending every fragment immediately can prompt the model to answer an unfinished question. I combined pause detection with punctuation and length checks. The buffer uses a six-character minimum and checks a 1.2-second timeout as new fragments arrive.

**When can the instructor start talking?** Our model service passes each completed sentence through my relay to the avatar renderer. Speech synthesis and lip sync can begin on the first sentence while the model generates the rest.

In our end-to-end tests, the avatar began speaking in approximately five seconds, with less than two seconds between subsequent sentences.

![Input buffering and overlapping response generation with speech playback](docs/timing.svg)

## Integration challenges and solutions

Our first phone test produced a blank video panel even though the microphone stream reached the server. I checked the RTMP-to-WebRTC bridge and configured SRS to advertise a public address the phone could reach. We also standardized the audio and video stream names across services. These changes enabled students to ask questions and receive synchronized video responses directly on their phones.

## Run the local demo

```sh
python3 demo/replay.py
```

With Python 3.9 or later, the [demo](demo/replay.py) runs the original question buffer on two sample Mandarin speech transcripts. It checks the text and voice APIs against a local mock server and delivers two sentences to a simulated TCP receiver. No model downloads or API keys are required.

## Technical documentation

The [integration guide](docs/integration.md) covers stream names, API payloads and setup. This repository includes the mobile client source, speech processing code and TCP relay. The team’s retrieval, model and avatar services are external to this repository.
