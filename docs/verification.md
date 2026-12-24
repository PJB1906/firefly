# Firefly verification

## Version 1.1

Seventeen automated tests passed, including the seven original regression cases. New coverage includes free-model tool routing and Gnani request formatting with simulated HTTP responses, stale approvals, recovery across several teams, restricted roles, hint and correction tracking, automatic vote checks, spoken numbers in English and Hindi, and follow-up after a bad capture. The tests include a vote that fixes only one clue, distinct feedback for a moving or stationary light and a teacher question that takes precedence. A model proposal test protects explicitly requested topics and rejects incomplete device lists. Static analysis found no issues.

The Android 1.1.0 release APK (build 3) launched in an Android 15 emulator, opened a hosted solo room, requested a moon challenge using the built-in planner, received a hint and recorded a corrected answer. The earlier build 2 was installed on a physical phone. The release APK uses development signing.

Local Chrome sessions completed a solo challenge and a ten-team device handoff. A separate live Serverpod Cloud test used OpenRouter to inspect team workload after two simulated phone failures. Both replacement reports passed verification. Earlier free model attempts fell back to the built-in planner. Gnani processed sample speech in Hindi through the hosted API and English through a simulated browser microphone. Testing with samples leaves classroom noise and real phone microphone quality unmeasured. See the [release notes](https://github.com/PJB1906/firefly/releases/latest) for the final builds.

## Reproduce a class with two phone failures

Run the [classroom simulation](../firefly_flutter/tool/classroom.dart) from the workspace root after installing dependencies. The command below creates one short-lived room on the public demo. Omit `--cloud` to use your own server at localhost port 8080.

```sh
dart run firefly_flutter/tool/classroom.dart --cloud
```

The hosted run passed fourteen checks. Ten anonymous team sessions represent fifty simulated predictions. After the first timer arrives, a Hindi text request reports two unavailable phones. The check verifies that a previous assignment ticket fails, accepted data survives and active teams can submit all remaining observations. The director then follows a Mars → Earth → Venus vote sequence. It changes the question, gives a hint, records a correction and waits for a revised vote. The script checks that the projector receives no private tickets and the teacher controls the reveal. The script uses the built-in planner. It does not call either external AI service.

## Version 1.0 baseline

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

## Version 1.0 release file checksums

SHA-256 hashes for the release artifacts

```text
da3a869beacb0bb62a19e890bb3da6d84b03de458622bc40ef53dea7acea4963  Firefly-Android.apk
10d83d872a7f144b199ab82026e68ed5447183b87d59d0816c55f517ac719f59  Firefly-Demo.mp4
```
