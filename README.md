# Firefly 4.1 · Expedition Edition

**If one phone dies, its group should still have a voice.** Firefly is a shared science lab for classrooms where learners outnumber connected devices. Designed for LightHouse × Serverpod, Track 01 · Here, Together.

[**Play Judge Mode**](https://firefly-lab.serverpod.space/?demo=judge) · [**Watch the 178-second film**](https://pjb1906.github.io/firefly/) · [Android test APK](https://github.com/PJB1906/firefly/releases/download/v4.1.0/Firefly-Android.apk)

**Expedition Edition** brings the illustrated landing page into the classroom. Follow the moving routes in Mission Control, review the Director’s proposed handoff on a paper ticket, then pass a phone between the pendulum and orbit labs.

[![Firefly, a lander and a mystery planet](docs/mission.png)](https://firefly-lab.serverpod.space/?demo=judge)

**[Run the 50-place challenge](https://firefly-lab.serverpod.space/?demo=arena)** · Join from another browser with the room code. Drop your signal on the team screen and restore it before the teacher approves. The server watches even if the teacher closes the tab. **Run unjoined teams** fills empty seats with labelled simulated readings. [See the five planning policies and their trade-offs](docs/verification.md) or [inspect all 825 results](docs/arena-400.json).

**One minute with Flight Director 6.0** · [Open the command centre](https://firefly-lab.serverpod.space/?demo=arena) and flag two phones. Gold arrows propose a transfer. Protect the first recipient and see the route change. Open **Compare routes & what if?** to test a third failure. Mint arrows show approved assignments. Each replacement still needs a verified reading.

[100 scripted scenarios](docs/scenarios-200.json) · [What the agent can do](docs/director.md) · [Reproduce the checks](docs/verification.md)

**Optional Claude review** · In **Ask director**, try “Team 2 lost its phone” and select **Claude · auto**. The free preview shows Haiku. Choose the two-phone example to see Sonnet. Only the labelled paid button spends a request. [Usage limits and comparison](docs/claude.md)

**Living Classroom Galaxy 2.0** · Tap a numbered satellite to inspect the group, flag its phone or bring it back. Try **All phones fail**. The Director stops when no safe route remains. Open **Teaching plan** to see why it prioritised a team and how the next action changed.

**Try to break the classroom.** [Launch the Judge’s Challenge](https://firefly-lab.serverpod.space/?demo=challenge). Flag Teams 2 and 4. Protect the first proposed recipient. Compare the revised plan and approve only if the teams can actually share. Inspect the approved alternatives under Mission replay → What if? End the room when finished.

**With two devices**, host a two-team class, invite a phone by QR and join Team 1. Send its pendulum reading. Ask the Director to cover Team 2, approve and complete the sky lab. Pass the working device to Team 2. Each group can now light its own star. Change a clue, try a wrong answer twice and see the Director suggest a partner. [Walkthrough](docs/judge.md) · [Verification](docs/verification.md) · [The Last Drop](https://firefly-lab.serverpod.space/?demo=water)

## The challenge

A lander loses its coordinates. One team has a pendulum. Another has three frames of the sky. Neither can identify the planet alone. The class has to decide what its observations prove, what they leave open and when to repeat an experiment.

Many classrooms have fewer connected devices than learners. Firefly gives each shared phone one job. Online groups work on the same live board. A teacher can also hand an assignment to an offline Android device by QR and scan the result back. There are no student accounts, names or photos to enter.

## Try it in under three minutes

Select **Rescue a classroom → Start guided challenge**. It creates a real Serverpod room and three anonymous sessions on one display. Send the pendulum reading. A simulated outage takes Team 2’s phone out of the experiment. **Parallel Universes** compares the labs in reach with and without sharing. Pause, then review the plan again. Approve the handoff to keep the first reading and unlock the sky survey. Try a bad reading and repeat that lab. Compare three frames, vote separately for both groups and solve each changed clue to unlock the reveal. A second miss requests help. In a regular class the teacher can choose to reveal early. For two physical screens, use **Host a class** and **Join a team** instead.

For a quick challenge, open **Ask director** in a class. Choose “Quiz me on moons”. Give a wrong answer on a team screen, read the hint, then correct it. For a live classroom surprise, tell the director “Teams two and four lost their phones” in a room with six or more teams. Approve the proposed transfers and return the replacement results. See [the director guide](docs/director.md) for voice, model routing, data handling and a judging walkthrough.

1. **One screen** — Choose **Start solo mission**. Use **Report an incomplete capture** to see how the director recovers. Repeat the trial, time five swings and send the reading.
2. **Make a claim** — Compare all three orbit frames. Select **Moving object** if the gold point moves, or **No movement** if it stays still. Combine both clues. Lock a prediction and answer the follow-up after the reveal.
3. **With a class** — Choose **Host a class**, pick 50 students and change the number of team devices. Try the goal “Compare mass and pendulum timing” and then “Search for moons in each sector”. Watch the plan change. Launch and share the seven-character code. One device joins per team. Use **Project** for a read-only screen.
4. **Plan for failure** — Use the menu on a waiting task to approve a handoff. The new team receives the missing instrument or sector. The old ticket stops working. An incomplete negative survey cannot unlock a reveal.

5. **Final Constellation** — Every team privately predicts a planet. The class sees a numbered star for each vote. The teacher can record offline choices and explicitly confirm an early reveal. A lost device still leaves the team in the vote count. Use an approved shared desk or record a teacher-assisted vote. Only sufficient evidence unlocks the reveal.
6. **Check understanding** — Change just the moon clue in the exit question. The teacher sees anonymous team totals, time to first reading and participation. Use **End class** to delete the room.

For a live presentation, use two teams. Ask the audience to explain which other planet would fit if only the moon observation changed.

![The Earth reveal, rendered with a textured sphere and an animated star field](docs/landfall.png)

## Classroom playbook

Give each table a timer, observer, recorder, skeptic and spokesperson. Rotate roles between runs. Tap the planets in the lab to tally anonymous predictions before measuring. Each team later sends one collective vote. The host locks the class claim. A student can defend a different hypothesis. The debrief explains the actual outcome even if the claim was wrong.

| Device | What it needs | What it can do |
| --- | --- | --- |
| Teacher | Connected browser or Android app | Launch and resume a room, distribute QR assignments, collect reports, request repeats, approve handoffs and reveal |
| Teacher offline | Existing loaded room | Show issued assignments and queue returned QR readings. Reconnect for final checks, repeat tickets and reveal. |
| Team online | Browser or Android app | Join by room and team number, run a lab, vote and answer the exit question |
| Team offline | Android app installed before losing service | Open **Offline lab**, scan an assignment, perform the simulation, show the result QR and reopen the saved result later |
| Projector | Connected browser | View live progress and the shared reveal without editing the room |

The QR dialogs also accept the full text printed under the code. Both devices must use the same mission. A scanned class summary gives offline groups a short result. Live voting and server validation need a connection. A closed browser cannot be relied upon to start offline. Teacher and student controls are in English with Hindi guidance for the opening and lab instructions.

## How the Flight Director works

The built-in planner runs on every room revision. The optional OpenRouter route calls an inspection tool, receives a limited projection of the class state and proposes a structured action. Teachers can type, or explicitly send a short recording to Gnani Prisma for transcription. They review and edit the transcript before requesting a plan.

* [Goal interpretation](firefly_core/lib/lesson.dart) trains a multinomial naive Bayes classifier at startup on a small set of authored examples. It selects a teaching focus among timing, orbital evidence and combined reasoning. Unsupported vocabulary falls back to reasoning. This is a narrow model with limited language coverage.
* [Evidence and planning](firefly_core/lib/firefly_core.dart) partition students and sectors, filter four hypotheses and rank open observations using expected information gain. The teaching focus influences which useful observation comes first. Contradictory or incomplete results get priority for a retry.
* [Server actions](firefly_server/lib/src/flight_endpoint.dart) evaluate each report against the assigned simulation, recompute the plan on each revision, compare votes to measurements, and select a low-load replacement if the teacher indicates a missing device. The teacher approves changes that discard or transfer work. The planner only sees the evidence, never the secret target.
* [Closed-loop coaching](firefly_server/lib/src/director/coach.dart) ranks replacement teams by workload, availability and instrument familiarity. It preserves accepted results, tracks handoffs, issues automatic vote checks and recognizes corrections. Outdated plans cannot overwrite newer evidence.
* **Limits** — The action set is bounded. The teacher indicates a lost device because a silent phone may be working offline. A score counts in-app corrections only. Speech and external models need service credentials, free quota and connectivity. No paid model fallback is configured.

## The science

This is a simulation. The phone does not measure another planet’s gravity. For a 25 cm ideal pendulum at a small angle the five-cycle time is `5 × 2π × √(0.25 / g)`. The experiment runs on a whole-second classroom clock. Its angle is enlarged on screen. Rounding deliberately makes two pairs indistinguishable.

| World | Gravity used (m/s²) | Clock | Natural moons |
| --- | ---: | ---: | ---: |
| Mercury | 3.7 | 8 s | 0 |
| Venus | 8.9 | 5 s | 0 |
| Earth | 9.8 | 5 s | 1 |
| Mars | 3.7 | 8 s | 2 |

The artificial survey puts one detectable trace in one assigned sector on a world with moons. It tests presence, not moon count. One positive detection is sufficient. To declare absence, the class needs all sectors. The model does not simulate actual exposure times, telescope sensitivity or orbital mechanics.

## Architecture and trust boundaries

* **firefly_flutter** uses Flutter, Riverpod, Canvas, SQLite on Android and browser preferences. The lab has a persistent result outbox. The device can retry with the same payload after losing connectivity.
* **firefly_client** is generated from the Serverpod endpoint. The API has launch, join, command and watch operations. A Serverpod stream emits room revisions. Its server loop checks PostgreSQL roughly once per second per subscriber. This is a classroom-scale design.
* **firefly_server** stores one PostgreSQL row per mission with a revision, expiry, hidden destination and JSON state. Row locks serialize writes. Role-specific responses keep the answer hidden until reveal. Repeated identical reports count once. Attempt numbers and new nonces invalidate replaced tickets.
* **firefly_core** contains the shared model, simulation rules, packet parser and planner. QR packets include an error-detection checksum. They are readable, not encrypted. A person inspecting an assignment can see its simulated signal. Use this as a cooperative activity, not a secure exam.
* Room access expires after six hours. Teachers can delete the room immediately. The server also sweeps expired rows at startup and every 15 minutes. Local resume data can remain on shared devices. Keep teacher and projector links private, avoid personal information in the goal, and clear app storage after a shared-device session. There is no school identity integration.

## How updates travel

The app sends short actions over an open WebSocket with individual acknowledgements. An HTTP endpoint remains available while it connects. Each committed update posts a room revision through Serverpod messages. Watchers retrieve an authorized projection from PostgreSQL and reconcile every ten seconds in case a notification was missed. Across multiple processes, immediate fan-out requires a shared message broker. The client rejects older revisions and refreshes after a disconnect.

A built-in monitor checks for disputed reports or a still-needed task waiting at least one minute after work has begun. It suggests a handoff and explains the available workload. The teacher can wait another 90 seconds, or approve and verify the replacement. The monitor makes no paid or background model calls.

[Field pilot checklist](docs/pilot.md) · [Tests and limitations](docs/verification.md)

## Run from source

Tested with Flutter 3.50.3, Dart 3.14.3 and Serverpod 4.2.0. Install the matching Serverpod CLI and the Android SDK for device builds. Use a clean workspace and keep development passwords private. The included local configuration uses Serverpod’s managed development and test PostgreSQL instances.

```sh
flutter pub get
dart run tool/local.dart
cd firefly_server
serverpod generate
dart run bin/main.dart --apply-migrations
```

In another terminal, from the repository root with Chrome installed, run

```sh
cd firefly_flutter
flutter run -d chrome
```

For a single web origin run `dart run tool/web.dart` at the repository root before starting the server. Open [localhost:8082](http://localhost:8082/). The web config route reads the API address from Serverpod. For an Android build use `flutter build apk --release --dart-define=SERVER_URL=https://your-project.api.serverpod.space/` inside firefly_flutter with your own API URL. The downloadable APK uses the Firefly Cloud project and a development signing key. It is a test distribution.

### Verification

To try the [50-learner simulation](firefly_flutter/tool/classroom.dart) on the public demo, run `dart run firefly_flutter/tool/classroom.dart --cloud` after installing dependencies. It exercises ten team sessions, two lost devices, a Hindi instruction and a team that changes its mind twice. See [how to reproduce it](docs/verification.md) for the scope and limits.

```sh
dart analyze
cd firefly_server
dart test
```

The automated suite covers goal-sensitive planning, all four mysteries, evidence gating, role projection, duplicate and stale packets, reassignment, incomplete negative surveys and vote feedback. See [verification notes](docs/verification.md) for live checks and limits.

### Deployment

For a separate project, use your own Serverpod Cloud account and replace the project ID in `firefly_server/scloud.yaml`. Run `dart run tool/web.dart` from the root, then `scloud deploy --await` from firefly_server. This project uses a prebuilt web directory with no pre-deploy hooks. Never commit `config/passwords.yaml`, signing keys or CLI credentials. Cloud supplies the managed database credentials. The public demo is hosted on a time-limited trial.

## Credits

* Planet textures by [Solar System Scope](https://www.solarsystemscope.com/textures/) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The maps have been resized, projected onto spheres and relit in the app.
* Planetary reference values from the [NASA planetary fact sheet](https://nssdc.gsfc.nasa.gov/planetary/factsheet/). Pendulum model from [OpenStax University Physics, Pendulums](https://openstax.org/books/university-physics-volume-1/pages/15-4-pendulums).
* Bricolage Grotesque, DM Sans and Noto Sans Devanagari are bundled with their SIL Open Font Licenses in [assets](firefly_flutter/assets).
* Built with the open-source Flutter and Serverpod starter, Material icons, Riverpod, mobile_scanner, qr_flutter, shared_preferences, sqflite, record, http and url_launcher. See [the lockfile](pubspec.lock) for versions. Codex assisted with implementation and testing. The opening landscape was generated with OpenAI image generation. External services are described in [the director guide](docs/director.md).
