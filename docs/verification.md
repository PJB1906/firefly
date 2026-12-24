# Firefly verification

## What was exercised

| Check | Result |
| --- | --- |
| Static analysis | `dart analyze` reported no issues. |
| Automated tests | Seven tests passed with Dart and embedded PostgreSQL. The suite includes all four destinations, role and evidence checks, tampered and old packets, repeat requests, negative survey coverage, planner focus and vote feedback. |
| Public web client | A clean Chrome session on the deployed root completed a solo run. It submitted an incomplete observation, recovered, used both instruments, revealed Earth, answered the changed-clue question, opened a 50-student class and displayed an assignment QR. |
| Serverpod Cloud | An external Dart client created ten team sessions for 50 simulated learners. The test observed a streamed update, ten reports, 50 initial predictions, ten team votes, a projector without private tickets and the correct reveal of Venus. |
| Android device | A physical phone joined a Cloud room and returned an eight-second gravity trial. It received the other team's evidence, voted for Mars and showed the correct reveal. Its network settings stayed unchanged. |
| Offline Android | A separate Android 15 emulator launched with airplane mode enabled. It accepted the assignment as text, stepped through the three orbital frames and generated a result QR. A restart followed by **Show saved result** produced the same decoded bytes. The teacher-side test client sent the decoded packet to the live room. |
| Demo | The captioned screen recording shows a local run of the Flutter app with a local Serverpod database. The independent cloud and device checks above are separate. |

## Boundaries

The 50-student run is an integration exercise with ten software sessions, not a classroom pilot. The QR check used an independent decoder on the rendered code. Physical camera-to-camera scanning, low-end device performance and sustained load have not been measured. Two software-rendered emulator configurations exited on the instrument screen. The same APK completed the offline check with host graphics and Vulkan disabled. The hosted trial can expire or be paused.

## Release file checksums

SHA-256 hashes for the release artifacts

```text
da3a869beacb0bb62a19e890bb3da6d84b03de458622bc40ef53dea7acea4963  Firefly-Android.apk
10d83d872a7f144b199ab82026e68ed5447183b87d59d0816c55f517ac719f59  Firefly-Demo.mp4
```
