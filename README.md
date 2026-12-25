# Firefly · A shared science lab for the whole class

**LightHouse × Serverpod · Track 01 — Here, Together** · Expedition Edition 4.1

**Firefly helps teachers run a group science experiment when students outnumber connected phones.** Its purpose is to give every team a chance to collect evidence, defend a prediction and learn from the result, even if a device fails.

**The problem.** Imagine 50 students sharing ten phones. One phone dies halfway through a lesson. Five students lose their instrument, the class loses a clue, and the teacher has to decide who can take on extra work.

**How it works.** Firefly assigns experiments to teams. Its planning assistant finds a working phone that can take the unfinished experiment. The teacher approves the move, the class keeps its earlier results, and the two teams take turns on one phone while keeping separate votes.

[**Open the live app**](https://firefly-lab.serverpod.space/) · [**Try Judge Mode**](https://firefly-lab.serverpod.space/?demo=judge) · [**Watch the 2:58 demo**](https://pjb1906.github.io/firefly/) · [GitHub repository](https://github.com/PJB1906/firefly)

[![Firefly’s Mystery Planet mission shows a lander below an orange planet and invites the class to identify its location using gravity and the night sky.](docs/expedition.jpg)](https://firefly-lab.serverpod.space/)

## Why students need each other

In **Mystery Planet**, a lander has lost its coordinates. One team times five swings of a simulated pendulum. Another compares three images of the sky to look for a moon.

Suppose the clock reads **five seconds**. On the classroom clock, Earth and Venus both fit. If the sky team completes its survey and finds **no moon**, only Venus fits. Ask the class what would change if a moon appeared. Now students have to explain which clue changed their answer.

The teacher sees the evidence arrive on a shared board. Each team makes its own prediction before the class reveals the planet.

## LightHouse × Serverpod deliverables

| Build guide | How to verify Firefly |
| --- | --- |
| **Track 01 · Here, Together** (§4) | [Join one classroom on two devices](#try-it-in-three-minutes). A student action changes the teacher’s board. Each team contributes evidence to one shared answer. |
| **Serverpod Cloud deployment · mandatory** (§§9, 11) | [Open the live app](https://firefly-lab.serverpod.space/) · Project ID `firefly-lab`. The [Flutter client](firefly_flutter/lib) connects to the deployed Serverpod backend. [See the live checks](#what-we-tested). |
| **GitHub repository · required** (§11) | [Public source code](https://github.com/PJB1906/firefly) · [Run locally](DEVELOPMENT.md#run-from-source) · [Automated checks](https://github.com/PJB1906/firefly/actions/workflows/verify.yml). The core demo needs no private credentials. |
| **Three-minute demo** (§12) | [Watch the narrated demo](https://pjb1906.github.io/firefly/) with English and Hindi captions. At **0:45**, two phones fail. At **1:15**, a team reconnects. At **1:25**, the class continues offline. |
| **Optional supporting material** (§11) | [Pitch slides from v4.0 (PDF)](https://github.com/PJB1906/firefly/releases/download/v4.1.0/Firefly-Pitch.pdf) · [Android build and pilot kit](https://github.com/PJB1906/firefly/releases/tag/v4.1.0). |

## Try it in three minutes

**Reviewing alone?** [Start Judge Mode](https://firefly-lab.serverpod.space/?demo=judge) and select **Start guided challenge**. One screen runs a teacher and two teams in a live Serverpod room. Send the timing result, approve the rescue and finish the sky survey. The phone failure is simulated. No account, installation or API key is needed.

**Have a laptop and a phone?** Try the live two-device challenge below. The remaining team places can be simulated.

| Time | What to do | What to look for |
| --- | --- | --- |
| 0:00–0:45 | On the laptop, [open the ten-team classroom](https://firefly-lab.serverpod.space/?demo=arena). On the phone, [open Firefly](https://firefly-lab.serverpod.space/), tap **Join a team**, enter the seven-character room code and join Team 1. | The teacher sees the phone join the same room. |
| 0:45–1:30 | On the phone, tap **Drop my signal**. Wait for the teacher’s proposed handoff. Tap **Restore my signal** before approving. | The backup plan disappears when the phone returns. This simulates a lost connection without changing device settings. |
| 1:30–2:15 | On the laptop, flag **Team 2** and **Team 4**. Select **Protect Team … · replan** for the suggested helper. | Follow the gold lines. The proposed route changes when a helper is busy. |
| 2:15–3:00 | Select **Run unjoined teams**. Select **Approve handoff**. If prompted, confirm only if the helper can scan a QR code. Run the unjoined teams again. | The simulation skips the connected phone. If Team 1 receives a lab, complete it on the phone. Earlier reports stay on the board. |

Select **End class** when finished. [Full walkthrough](docs/judge.md) · [Android test APK](https://github.com/PJB1906/firefly/releases/download/v4.1.0/Firefly-Android.apk)

[![Mission Control shows ten teams in orbit. Gold lines connect the failed phones of Teams 2 and 4 to Teams 6 and 8. The teacher can protect a helper or approve the plan.](docs/recovery.jpg)](https://firefly-lab.serverpod.space/?demo=arena)

*An example from a test room. The gold lines show proposed handoffs. A lab counts as complete only when the server accepts its reading.*

## What the Flight Director decides

The Flight Director is the teacher’s planning assistant. It watches which observations are missing, which teams are available and whether a vote contradicts the class evidence.

- **When a phone fails**, it compares possible helpers by workload, connection and experience with the instrument. The teacher approves any transfer. If no device is available, the Director stops.
- **When the situation changes**, it recomputes the plan. Serverpod rejects an approval based on outdated evidence.
- **When a vote conflicts with a reading**, it asks the team to compare the clues. A follow-up question changes one clue to check the team’s reasoning.

The built-in planner handles the demo. In a six-team class, a teacher can also open **Ask director** and say *“Team two lost its phone. Team six is already busy.”* Gnani transcribes the request in Hindi or English. The teacher reviews the transcript before requesting a plan. Check that Team 6 stays out of the proposed route. [Director logic and OpenRouter](docs/director.md) · [Claude routing and spending limits](docs/claude.md)

## What happens without internet?

A teacher can show an assignment QR code to a team with the [Android app](https://github.com/PJB1906/firefly/releases/tag/v4.1.0) already installed. The team runs the lab offline and shows a result QR code back to the teacher. If the teacher also loses connectivity, the loaded room queues the reading. **Server verification, live voting and the final reveal need a connection.**

## What runs on Serverpod Cloud?

The live deployment uses project [**firefly-lab**](https://firefly-lab.serverpod.space/). Flutter runs the instruments on web and Android. Serverpod streams keep the teacher and team views in sync. PostgreSQL stores each room’s assignments, reports and votes. The server checks who can act, rejects duplicate or outdated work and keeps the destination hidden from the team views until reveal.

[Server endpoint](firefly_server/lib/src/flight_endpoint.dart) · [Planning and simulation](firefly_core/lib/firefly_core.dart) · [Run locally](DEVELOPMENT.md#run-from-source) · [Science model](DEVELOPMENT.md#the-science) · [Credits](DEVELOPMENT.md#credits)

## What we tested

| Check | Result |
| --- | --- |
| Every pair of failed phones among ten teams | **45/45** simulated cases kept eight reports and recovered two missing labs. |
| Ten connected test clients | Completed **50 scripted role turns** and returned ten reports. |
| Two live browsers | Tested signal loss, recovery, offline QR exchange with simulated camera feeds, voting and the reveal. |
| Physical Android phone | Completed both solo instruments and reached the correct Venus debrief. |

**Why compare helpers?** Across [165 simulated scenarios](docs/verification.md), the planner proposed 19 QR handoffs compared with 204 for a fixed rotation. The busiest helper could receive four jobs instead of two. That trade-off is why a teacher can protect a busy team and ask for a different route.

These are engineering tests. We have yet to measure learning outcomes in a classroom. Under concurrent test traffic, a request timed out and the expected helper was sometimes unavailable. Separate reruns passed. [Verification and limitations](docs/verification.md) · [Pilot checklist](docs/pilot.md)

## What comes next

We want to measure how often teams finish their own predictions after sharing a phone, and how long the class waits for a replacement. We also want to shorten the first load on slow connections. A second playable mission, [The Last Drop](https://firefly-lab.serverpod.space/?demo=water), already uses the same team structure to investigate conflicting readings in a simulated water survey.
