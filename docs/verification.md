# Firefly verification

## Version 4.1.0 · Expedition Edition

Build 21 extends the landing page artwork, instrument animations and printed field sheets to the shared Flutter client. The server and planner are unchanged.

- Installed the release APK on a physical Android phone and matched the installed SHA-256 digest. In solo mode the pendulum returned five seconds, the third sky frame showed no motion, and the Venus prediction reached the correct debrief.
- Checked the teacher controls at 1440 × 890 and the student lab at 390 × 844 in Chrome. Selected failures, proposed routes and teacher approval share one view on a wide screen.
- Local checks covered 11 Flutter tests, 47 server tests and 100 planner scenarios. The phone exercise did not include a live microphone or physical camera exchange. Prior provider benchmarks and classroom simulations below retain their original scope.

## Version 4.0.0 · Flight Director 6.0

The [arena](https://firefly-lab.serverpod.space/?demo=arena) models **50 places on ten shared devices**. The cloud sweep uses three workers and a fresh ten-team room per failure pair. For each of 45 distinct pairs, the host freezes two devices, submits eight synthetic observations, obtains a built-in recovery plan, approves it and verifies all ten results with the two jobs moved off the failed devices. This exercises the room and planner, not 50 physical clients or students. A separate test uses ten concurrent Dart clients and checks that each observes the first accepted reading.

An initial cloud run stopped after nine pairs when the background watch advanced the initial revision. The server now records the initial observation at launch. An integration assertion checks the first patrol leaves the revision unchanged. Stale teacher actions are still refused.

### Build 20 evidence

- A separate cloud run with ten independent clients submitted ten ticket-based readings and five ordered role checks per team. All 50 scripted turns were recorded in 19.99 seconds including joins, reports and the final host snapshot. The host did not batch-fill any readings. These clients use scripted answers.
- On one physical Android phone the installed APK matched the release hash. In the 50-place room the host flagged Teams 2 and 4 and filled unjoined teams. The board showed eight verified readings and two open, with approval still pending. No device radios or cameras were used for this test.
- Two Chrome contexts shared a hosted room. One judge withdrew a simulated outage before approval. With two other phones flagged, seven simulated reports appeared and the joined team retained its work. The host approved a plan. With every device flagged, the planner stopped.
- The unattended probe left a joined client silent for 28 seconds with no host polling. A stored proposal was visible on return. After a heartbeat and eight seconds the backup was withdrawn with zero approvals. The first local run on a stale development process missed the startup timer. The hosted test and the database integration test both passed.
- The lesson probe rejected a student publishing a prompt, concealed the solution, supplied a hint, rejected a repeated attempt and recorded a correction.
- Three clean Chrome visits to Judge Mode reached the controls in 5.110, 5.102 and 5.061 seconds. In a separate 4.0 browser test with simulated QR camera feeds, the preloaded offline teacher desk reconciled after reconnecting. Observed join, first report, transfer, vote and reveal delays were 618, 562, 596, 988 and 718 ms. These are samples from one run, not latency guarantees.
- The 178-second film combines earlier labelled demonstrations with an uninterrupted ten-team recording, a two-browser signal simulation, animated evaluation results and a QR link to the guided game. The Indian English narration, fictional Hindi teacher and soundtrack are reused from the earlier production. Voice and model footage is historical. No fresh paid model or speech quality test is implied.

### Offline planner comparison

[Raw results](arena-400.json) cover every pair and triple of failures on ten devices. Of the survivors one is protected by a deterministic index, odd-numbered devices are online and even-numbered ones need QR. The fixed baseline takes the first available distinct helpers in ascending order. Peak includes each device’s original job.

| Policy | Labs in reach / 1,650 | QR handoffs | Instrument changes | Peak jobs |
| --- | ---: | ---: | ---: | ---: |
| No sharing | 1,200 | 0 | 0 | 1 |
| Fixed rotation | 1,650 | 204 | 259 | 2 |
| Director default | 1,650 | 19 | 206 | 4 |
| Online first | 1,650 | 0 | 225 | 4 |
| Same instrument | 1,650 | 225 | 0 | 4 |

The default saves 185 QR handoffs relative to fixed rotation but can double the busiest helper’s load. Each row aggregates the same 165 scenarios. Reachability assumes QR delivery is possible. It does not measure completion time, learning gains or language-model quality. No paid calls are needed.

From firefly_server run `dart test` and `dart run tool/evaluate_arena.dart`. From firefly_flutter run these in a test environment. Omit --cloud for a local server with PostgreSQL and restart the server after changing its startup timers. The sweep creates and closes 45 rooms.

```sh
dart run tool/arena.dart --cloud --pairs
dart run tool/arena.dart --cloud --roles
dart run tool/arena.dart --cloud --monitor
dart run tool/arena.dart --cloud --lesson
dart run tool/resilience.dart --quick --cloud
```

## Version 3.0.0 · Flight Director 5.0

**Android build 18 and the public Serverpod app.** The deployed JavaScript matched the local release hash. The install was verified against the release APK on one physical Android device. On that phone, the guided run retained a five-second reading, compared one reachable lab with two, transferred the survey, rejected a deliberately bad observation and accepted a repeat. A moving point identified Earth. Two stars and two verified comparisons unlocked the correct debrief. The device stayed online.

**Browser checks on build 18.** The guided room blocked an early survey and early reveal, accepted a retry after transfer, offered a hint after a miss and switched from teacher help to a verified peer. Six-team checks covered protecting the first helper, an all-phones-down refusal, two accepted replacement readings and anonymous report export. The 390-pixel browser also completed recovery. The Last Drop reached the survey decision. A separate disconnected browser caused a proposed handoff that was withdrawn on reconnect. Five crew roles were checked.

**QR round trip.** Chrome loaded all sessions online. With the lab browser offline, its first camera scan received a sky assignment. After three frames it generated a return code. The teacher browser was then taken offline before its first scan. One provisional result waited for sync. After reconnection the server accepted it. The class corrected Mars to Venus, recorded Team 2’s vote, revealed Venus, answered an exit question and closed the room. The camera feeds used generated QR frames. Real cameras were not retested for 3.0. A browser must finish loading its decoder online. The packet text remains available.

**Latency.** A 20-vote Serverpod stream run on the first 3.0 deployment gave 433–606 ms, median 497.5 ms. The separate final browser run measured 569 ms to join, 630 ms for the first report, 750 ms for the handoff, 1,452 ms for a vote and 591 ms for reveal. These measure from the browser action to the other browser exposing the update. They include browser overhead. Five fresh Chrome visits on build 18 reached first contentful paint in 580–1,732 ms (median 596 ms). The guided button became available in 4,985–5,527 ms (median 5,123 ms). Concurrent browser tests were sometimes slower. No one-second guarantee.

**Repeatable tests.** Static analysis was clean. The 3.0 suite passed 45 server/core tests, 9 Flutter tests and 100 regression fixtures. The first 3.0 rollout recovered both labs in all 15 pairs of simulated failures among six devices. The last build changed the browser decoder loading, signal labels and guided retry button. The server logic stayed the same. Use the [pilot kit](https://github.com/PJB1906/firefly/releases/download/v3.0.0/Firefly-Pilot-Kit.zip) for raw stream times, scripted outcomes, an anonymous example and a blank protocol. There are no student outcome data.

**Model boundaries.** Gnani transcribed a fictional teacher’s Hindi command. The free model returned an unusable plan on that run and the built-in path handled the transfer. A separate [preference comparison](claude.md) succeeded on Haiku and free OpenRouter. The film uses an explicitly labelled Sonnet example from 2.1, simulated QR camera feeds, edited sessions, prior mission visuals and explanatory animation.

With Playwright and Chrome available, run `node tool/guided.cjs` for the networked guided path and `node tool/startup.cjs` for cold visits. Set `FIREFLY_VISITS=5` for the shorter startup check. Both use the public Judge Mode by default. Set `FIREFLY_URL` to test a local Judge Mode URL.

## Version 2.1.0 · Teacher-selected Claude review

**Local.** Static analysis was clean. All 39 server tests, nine Flutter tests and 100 scripted scenarios passed. In the database concurrency test, four sessions competed for the last available Sonnet reservation. Exactly one succeeded. See [budget tests](../firefly_server/test/integration/budget_test.dart) and [routing and provider tests](../firefly_server/test/claude_test.dart).

**Production.** Two paid calls in the hosted challenge returned model-assisted proposals. [Examples and limits](claude.md). After teacher approval the two-team plan showed both replacement readings received. The automated check expected different wording. A separate built-in replay verified the downloaded report with four accepted readings, two reassignments and two recoveries. All 15 simulated pairs of failures among six teams passed. The ten-client exercise, the four worlds, water recheck, lost connection and reconnection, protected team, invalid reading, no eligible recipient, shared votes, five roles, peer help and guided transfer were exercised in test rooms.

**Voice and QR.** A fictional Hindi recording went through Gnani and the reviewed request used free OpenRouter. The browser lab was loaded and the scanner primed online before disconnecting its browser context. Simulated camera feeds exchanged the assignment and result with the online teacher. The team corrected its vote, received the reveal and answered the exit question.

**Timing and device.** Across 20 scripted vote updates, delivery to the host stream took 411–493 ms, median 435.5 ms. These are client stream times on one network. Browser startup and rendering are separate. The installed Android 2.1.0 build 16 matched the APK digest. After a connection error during rollout, a retry opened a live challenge on the phone. Both routing previews were verified there. Paid calls ran in the web classroom. No new physical camera test or classroom pilot is claimed.

## Version 2.0.0 · Flight Director 4.0

**What was tested.** The 2.0 release cycle covered 27 server tests, 9 Flutter tests and [100 scripted cases](scenarios-200.json). These include variations of the same command templates. They do not measure speech accuracy or classroom learning. Run `dart run tool_eval.dart` in firefly_server to repeat the fixtures. The final server regression covers a protected, overdue orbit lab after two transfers. A valid first pendulum report must remain usable even when the Director cannot move that orbit lab.

**Hosted exercises.** On Serverpod Cloud, all 15 pairs of simulated phone failures in a six-team class passed recovery checks. The scripted clients also exercised a 50-learner, ten-team class, the four Mystery Planet outcomes, shared-device predictions, targeted hints, peer assistance and The Last Drop. The browser challenge compared routes, protected a proposed recipient, approved an alternative and downloaded the anonymous report. A separate browser lost its connection, then reconnected before approval. The proposal cleared and five crew checks reached the host. Two-session and guided checks used real rooms with test clients. There was no classroom pilot.

**Voice and offline.** A synthetic Hindi request went through Gnani, transcript review and free OpenRouter. A disconnected browser read the assignment and returned its result through simulated camera feeds. The online teacher verified it. The run included a conflicting vote, correction, early reveal and exit check. The 110-second film edits together multiple sessions, including a local 2.0 challenge, hosted browser tests and labelled 1.7 Android footage. Voices are synthetic. The final APK is build 15. No new optical camera test was performed for this release.

**Model comparison.** Four scripted instructions were each run twice using `dart run firefly_flutter/tool/competition.dart --cloud --model`. All four built-in plans met the assertions in 409–550 ms. The free path returned three model-assisted plans and one built-in fallback in 11.2–16.3 seconds. The model chooses an inspection and proposes an action. The server computes routes and checks constraints. These four cases cannot demonstrate a model advantage. Teacher approval is required to transfer work.

**Timing.** [20 fresh browser visits](https://github.com/PJB1906/firefly/releases/download/v2.0.0/Startup.csv) to build 14 had a median first paint of 1.124 seconds and median guided readiness of 4.793 seconds (nearest-rank p95 6.137, worst 10.728). Other checks were running concurrently. This measures fresh clients against an existing deployment, not a fresh server. [20 votes to the next visible frame](https://github.com/PJB1906/firefly/releases/download/v2.0.0/Vote-timings.csv) on the first 2.0 deployment took 527–735 ms, median 575 ms. A separate run of 200 sequential stream updates excluding rendering had median 510 ms, p95 807 ms, worst 1,925 ms and 194 under a second. The QR exercise saw one 1,034 ms vote and a 1,059 ms handoff. Neither startup nor subsecond delivery is guaranteed.

[Download the pilot kit and timing samples](https://github.com/PJB1906/firefly/releases/download/v2.0.0/Firefly-Pilot-Kit.zip). The release checks span successive 2.0 builds. Provider and benchmark runs were not repeated after the status and overdue-lab fixes.

## Version 1.7.0 · No Team Left Behind

The release suite passed 24 backend tests and 8 Flutter tests. The ten-team test covers different numerical problems, authorization and invalidation on repeat. Use `dart run firefly_flutter/tool/inclusion.dart --cloud` for the four-room comparison exercise. Use `dart run firefly_flutter/tool/speed.dart --cloud --extended` for 200 sequential vote-to-stream observations. Stream timings exclude browser rendering.

On the first 1.7 deployment a physical Android phone (build 11) joined the laptop teacher. The teacher approved a simulated Team 2 failure. The same phone completed both labs, recorded distinct predictions and reached two stars. After two deliberately incorrect changed-clue answers, the prompt switched from teacher assistance to Team 1 when it qualified. Both comparisons passed before the Venus reveal. A separate browser run used synthetic Hindi with Gnani and free OpenRouter, disconnected a browser, exchanged QR data through simulated camera feeds, corrected a vote and closed the room. The guided delayed transfer, six-team challenge, Last Drop outlier, ten-client exercise and all 15 simulated failure pairs passed.

[Twenty fresh Chrome contexts](launch-170.csv) on that deployment had median first paint 1.612 s and median guided action availability 5.147 s, nearest-rank p95 6.323 s. Other tests ran concurrently. These are client visits with an existing backend. [Twenty visible updates](vote-170.csv) had median 506 ms. All twenty were under a second in that run. The original test then timed out waiting for reveal with only one team’s prediction. The test now records both votes. A separate QR run saw 1,021 ms for one vote. No latency guarantee is implied.

The 104-second film combines separate 1.7 sessions, including Android screen captures, teacher-browser recording and simulated camera feeds. Narration and teacher voice are synthetic. The final build 12 adds Science mosaic, numeric recording, additional Hindi prompts and launch navigation changes. The film shows build 11. A group activity or prediction cannot establish individual learning.

## Version 1.6.0 · Every Student Matters

[Open Judge Mode](https://firefly-lab.serverpod.space/?demo=judge) · [Walkthrough](judge.md) · [Server checks](checks-160.txt) · [Fresh visits](launch-160.csv) · [Visible updates](vote-160.csv)

* A student with one verified task missed the 18-second heartbeat threshold. An approval based on the old recipient list failed. The new routes excluded both silent and protected groups. All 15 simulated two-device combinations preserved three verified reports and recovered six. Ten independent software clients received the same update.
* A browser student went offline and triggered a proposal. Protecting the proposed recipient changed the plan. Reconnection withdrew it. The five role checks, replay and theatre were exercised. The server rejected skipping ahead. Separate tests exercised the randomized survey and retry.
* Android 1.6.0 build 10 matched the installed APK checksum. On the phone, a delayed guided handoff kept a five-second reading, transferred the sky survey, accepted no movement and reached the Venus debrief. Two sessions were hosted on that phone. In a separate browser test a fictional Hindi teacher used Gnani and free OpenRouter. A disconnected student browser exchanged QR data via simulated camera feeds. No real pupil data was used.
* The release run on Serverpod Cloud measured 20 fresh Chrome contexts on one laptop during other work. First contentful paint median 1.752 s. Judge action available median 5.378 s, nearest-rank p95 9.492 s, maximum 9.967 s. These were fresh contexts in the same browser process, not forced backend cold starts. The five-second readiness target remains open.
* Twenty vote-to-frame changes had a median of 552 ms. 19 were under one second. A separate 20-event stream test gave a 503.5 ms median, all below one second. Results depend on the network and client load. Measurements were made on the initial 1.6 web rollout before the guided heartbeat and QR confirmation follow-up.
* Reproduce on the deployed service using `dart run firefly_flutter/tool/director_check.dart --cloud` and `dart run firefly_flutter/tool/resilience.dart --cloud`. For browser measurements, use Chrome with Playwright installed, run `node tool/startup.cjs`, then set LIVE=1 for `node tool/blackout.cjs` and `node tool/latency.cjs`.
* The film uses 1.3 classroom footage and new 1.6 browser captures. The two-browser reenactment uses local Serverpod, a real browser offline toggle and built-in planning. Time is compressed. Simulated camera feeds and synthetic voices are used. Role checks are activity counts, not proof of individual participation.

## Version 1.5.0 · Living Classroom

| Experiment | Observation |
| --- | --- |
| [Simulated device losses](resilience-150.txt) | All 15 combinations of two failures in six teams preserved three reports and reached six verified reports on Serverpod Cloud. |
| Ten-client fanout | Ten separate Dart clients watched the same room and all received the first report. These clients ran on one machine. |
| Teacher control | Changing the protected team invalidated the old approval. The revised handoff respected the constraint. |
| Android 1.5.0 build 8 | Installed APK matched by SHA-256. Phone hosted a live room. A separate client joined Team 2 and withheld heartbeats. Free OpenRouter proposed Team 4. When Team 2 returned an accepted report, the proposal disappeared. |
| Two browser contexts | In local and production tests, putting the student browser offline triggered a warning and proposed transfer. Reconnecting before approval withdrew the proposal. |
| The Last Drop | Server rejected a student submitting for another team. Recheck resolved the mismatch. Local and production browser runs completed all six reports, retry and nomination. |
| [Concurrent browser benchmark](vote-150.csv) | Median 687 ms, 18 of 20 visible vote changes under one second, maximum 1738 ms. Other automated tests ran concurrently. The separate stream test measured 469 ms median, 20 of 20 under one second. |
| Fresh load | During that run, home labels appeared at 8.23 and 6.11 seconds. HTML navigation appears before Flutter loads. No guaranteed cold-start time. |
| QR and voice | Synthetic Hindi teacher through Gnani, free OpenRouter handoff, browser network off, simulated optical assignment and result feeds, accepted report, corrected vote, reveal, exit and cleanup. |
| Regression | Static analysis, 22 server tests and 8 Flutter tests passed. |

Run `dart run firefly_flutter/tool/resilience.dart --cloud` from the repository root to reproduce the room tests. Use `--quick` to omit the 15 simulations. With Chrome and Playwright installed, set `LIVE=1` and run `node tool/blackout.cjs` to check disconnection and the survey. See [judge guide](living.md) for scope. The checks use software clients. No pupil outcomes were measured.

The 100-second film uses 1.3 classroom recordings, 1.4 simulated Blackout with free OpenRouter, and 1.5 local browser captures. The final two-browser sequence uses built-in Autopilot and compresses the grace period. QR feeds are simulated. Voices are synthetic.

## Version 1.4.0 · Mission Blackout

[Choose two teams](https://firefly-lab.serverpod.space/?demo=blackout) on a connected host. This is a six-team simulation. It submits readings through Serverpod and changes simulated team availability. It does not disconnect anyone's hardware.

| Check | Observed in this release |
| --- | --- |
| Physical Android, build 7 | Selected 3 and 6. The built-in planner proposed 1 and 2. Approved and simulated incoming readings. Three preserved, two reassigned, six verified in 31.9 seconds including review. Installed APK hash matched. |
| Production Chrome | Selected 2 and 4. Approved, injected a bad capture, issued a new trial, reached six verified reports, simulated conflicting predictions and closed the room. |
| Independent browser views | [20 vote changes](vote-140.csv) from input to teacher update and next frame, 448–696 ms, median 518 ms. Join 475 ms, first report 458 ms, handoff 485 ms, final report 624 ms, reveal 542 ms. |
| Cloud stream | Separate 20-event run, median 445.5 ms to host stream. Both runs were on one development machine. Networks and cold starts vary. |
| Fresh browser | Home labels after 6.42 and 7.22 seconds. Separate direct Blackout navigation reached first contentful paint at 1.70 seconds and team selection at 11.07 seconds. Compressed live JavaScript decoded to the local release hash. |
| Voice | Gnani transcribed a fictional Hindi teacher saying टीम दो. Free OpenRouter requested workload inspection. Approval passed. Provider availability can change. |
| Offline exchange | A browser received the assignment and returned the result with simulated camera feeds. The teacher remained online. No new physical camera test for this release. |
| Scale | Ten simulated teams, ten accepted reports, fifty simulated predictions, ten team stars, reveal, exit and room closure. |
| Local checks | 22 server tests, 8 Flutter tests, static analysis and a narrow reduced-motion Blackout run. |

The film combines earlier 1.3 classroom screen recordings and 1.4 Blackout captures. The teacher and narration are synthetic. Camera feeds are labelled. The final QR opens the live challenge. No classroom learning outcomes have been measured. Use the [pilot protocol](pilot.md) separately.

## Version 1.3.0 · Hindi review and live updates

### How the classroom behaved

- Android build 6 joined a Chrome teacher room on Serverpod Cloud. The eight-second reading arrived, the director flagged the delayed sector and the teacher confirmed a handoff. The original reading survived. Team 1 reported a moving moon. A wrong vote brought the new question into view. A teacher-recorded vote lit the second star. Both devices showed Mars. The teacher received one correct Mercury exit answer from the phone.
- Three uses of the same fictional Hindi utterance identified Team 2 without editing. These covered Hindi and bilingual settings, including the Chrome microphone simulation. Gnani returned “टीम दो का फ़ोन बंद है” at the start of the instruction. Free OpenRouter inspected workload, proposed a handoff, and the teacher approved. These are repeated trials of one recording. Accuracy across new voices, dialects and classroom noise is unknown.
- The [narrated film](https://github.com/PJB1906/firefly/releases/download/v1.3.0/Firefly-Demo.mp4) uses connected teacher and team sessions and a separate browser with its network disabled for the offline lab. The two QR scans used simulated camera feeds. The earlier physical two-camera check is in the 1.2 notes below.
- Both two-screen judge paths, the solo retry, the direct judge link and the pilot CSV export passed. The 18-check cloud simulation used ten software teams and fifty predictions. No participating pupils or measured learning gains are claimed.
- Local validation passed 22 server tests, 8 Flutter tests, formatting and static analysis. The last server-only correction makes the activity log show a resolved vote even if no team answered the optional question.

### Timing a vote

Two separate Chrome contexts run on one laptop. The student alternates between a contradictory prediction and the right answer. A teacher-side observer checks for a new matching Flutter accessibility label and records the next animation frame. The timer starts at the student’s pointer-down event. This includes input handling and the server round trip. It does not measure physical display scanout. The older 1.2 polling measurement below uses a different method.

| Live measurement | Result |
| --- | --- |
| Command to teacher stream, two Dart clients | 20/20 below 1 s, median 434.5 ms, range 404–549 ms |
| Student pointer to teacher frame, first completed run | 20/20 below 1 s, median 513.5 ms, range 460–711 ms |
| Browser run overlapping a server rollout | 19 updates in 466–557 ms, last observation timed out after 9.5 s |
| Fresh room after the server correction | 20/20 below 1 s, median 519.5 ms, range 463–566 ms |

The run after the server correction verified the resolved activity message. It measured 539 ms and 593 ms for reports, 469 ms for the handoff and 541 ms to start the reveal. The first completed browser run measured 563 ms and 677 ms for the two reports, 592 ms for the handoff and 861 ms to start the reveal. These separate checkpoints poll for the expected accessibility state. A cold room join took 1,683 ms in that run and 566 ms in the film capture. These measurements preceded a browser startup adjustment.

### Room connection

The new browser bundle opens a temporary join stream as the home screen starts. No room key or assignment is needed. The client closes the unused stream after 30 seconds or when another path is chosen. A fast code entry using this bundle with the production backend reached the teacher in 480 ms, compared with 1,706 ms on the previous bundle in a separate diagnostic run. A separate test waited on the home screen until the temporary stream expired. The client opened a fresh connection and joined successfully in 1,596 ms. A single trial cannot establish a typical time. Network startup, interrupted connections and cloud rollouts can exceed one second. Keep sessions connected and avoid deploying during a lesson.

Download the [individual browser observations](vote-latency.csv). The timeout is recorded with a blank duration.

To reproduce, use Chrome and install Playwright in a local Node environment. Run the following in PowerShell at the workspace root. The browser check creates and closes a disposable classroom. The stream script requires Dart dependencies.

```powershell
npm install --no-save --package-lock=false playwright
$env:LIVE = '1'
node tool/latency.cjs
dart run firefly_flutter/tool/speed.dart --cloud
```

## Version 1.2.0 · Final Constellation

The classroom simulation passed all 18 checks both locally and on Serverpod Cloud. It tests ten software teams, private team choices, two teacher-recorded predictions, a blocked premature reveal, the exit check and immediate deletion. The [pilot protocol](pilot.md) is for a future teacher-led session. No results from actual pupils are claimed.

### Live tests

- A physical Android device running build 5 joined a Chrome teacher room. After a five-second timer reading, the built-in director flagged the missing sector after 61 seconds of assignment age. The teacher approved the handoff. The phone received the survey, found motion, voted for Mars, answered a timing question and changed the vote to Earth. The teacher recorded the other group’s vote, the class lit both stars and revealed Earth. The phone correctly picked Venus on the exit question. The teacher saw one correct team reply and ended the room. Both screens returned home.
- In another room, the same phone scanned an assignment from the laptop with Wi-Fi and cellular data disabled. A stationary trace produced an offline result QR. The laptop camera accepted the code. Both network settings were restored. This tested a connected teacher and an offline learner.
- The fictional Hindi sample from the earlier film went through Gnani. Some direct speech tests transcribed the team number as 32. Out-of-range recovery was refused. In Chrome, the simulated microphone produced a Team 2 transcript. The reviewed Hindi command went through free OpenRouter, workload inspection, approval and reassignment. Check the displayed team before applying any plan. No learner speech was used.
- The one-browser demo ran with the live backend. The [uncut recording](https://github.com/PJB1906/firefly/releases/download/v1.2.0/Firefly-Live-Class.mp4) shows two independent Chrome sessions in real time, aligned side by side. It covers the instruments, a teacher-reported failure using the built-in planner, a vote conflict, revision, reveal and exit check. The room was deleted.

### Synchronization

Run `dart run firefly_flutter/tool/speed.dart --cloud` to create a disposable live room. Omit the flag for localhost. The script waits for the command relay and measures a vote from send until the matching revision reaches a separate client’s host stream. One local run measured a 47 ms median. The deployed run measured a 446.5 ms median, a range of 439–594 ms and 20 of 20 below one second. The older release with HTTP writes and periodic refresh measured 3 of 12 below a second, with a 1,267.5 ms median. These are separate network runs, not controlled laboratory benchmarks.

A different check measured the interval from a click to new accessible text on another screen in two clean Chrome contexts on one laptop. These approximate visible timing, including automation overhead. Initial joining uses HTTP. Under simultaneous video capture, four of six changes took under a second. The reveal took 1,066 ms.

| Browser action without recording | Time to other view |
| --- | ---: |
| Join | 1,885 ms |
| Timer report | 761 ms |
| Approved handoff | 651 ms |
| Survey report | 895 ms |
| Team vote | 856 ms |
| Reveal | 875 ms |

Cloud placement, network latency, device performance and traffic can change the result. No guarantee of a one-second update across a full physical classroom is implied.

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
