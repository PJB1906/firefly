# Flight Director · Field guide

## Version 6.0 · While the teacher is away

The ten-team challenge starts with monitoring on. Every five seconds the running Serverpod instance scans active opted-in rooms. A joined device silent for more than 18 seconds can trigger a backup. The server locks the room, rechecks the signal and records the proposal in PostgreSQL. A returning device can withdraw an unapproved route. A restart resumes observation from the stored room while it remains valid. If the server is suspended, checks wait for it to resume.

The monitor uses the built-in planner. It spends no model credits. It cannot approve its own handoff, prove that a student is absent or guarantee a QR delivery. The teacher can decline, protect a helper, change the time available or request a model review. In the arena, a team can only simulate its own failure. The host can fill unjoined slots with synthetic results. Use real reports in a real class.

[Hosted Claude routing, spending controls and comparison with free OpenRouter](claude.md)

## Flight Director 6.0

Open **Teaching plan** in the teacher room. A Serverpod decision loop re-evaluates the class after changes. It ranks interventions, records changes of focus and sends each team its own next question. A disputed reading takes priority over moving a lab. A vote incompatible with the timer calls for a timing check. A different mismatch calls for another look at the sky. A team that struggles with the changed clue gets a hint, then help from a group that has solved a comparison or the teacher. The policy reads evidence, roles, attempts and deadlines without seeing the answer key. Its journal records reasons and counts.

**Parallel Universes** applies two policies to the same snapshot. The baseline counts reachable original devices and retained readings. Sharing also considers approved assignments or the proposal under review. The places shown use team sizes. They assume a working device can be passed around. A recovered lab requires an accepted measurement. Neither figure measures how many students learned.

The **Living Classroom Galaxy 2.0** distinguishes a missing signal, a disputed reading, a proposal and an accepted measurement. Select a team to inspect its lab. Teacher flags simulate an outage. A missing heartbeat gives the teacher a reason to check with a team.

## Allocation and approval

In a six-team classroom try “Team two has lost its phone. Team six is already struggling, and we have less than a minute left.” Verify the recipient, protection and proposed timer before approving. For manual flags use **Set multiple constraints**. The parser recognizes a subset of English, Hindi and Hinglish. Keep one request per clause and name the teams. Ambiguous or unsupported combinations can require clarification. The free model switch lives under Devices, model & time limit or in Ask director.

1. The teacher board watches reports and device signals. A new revision or a signal change cancels stale local proposals.
2. With Claude, Firefly chooses the inspection locally and asks for one proposal. With free OpenRouter, the model selects an inspection and proposes an intervention. Server tools contribute evidence, aggregate vote conflicts and candidate allocations to the second request. The planner and fallback are deterministic. The decision record shows operations and results.
3. The server compares peak workload, extra QR transfers, instrument changes and load distribution. The work estimates assume current tasks and connectivity. They do not predict elapsed teaching time.
4. A teacher approves changes. The server recalculates under the room lock, checks the revision and allocation, then records alternatives. The activity report counts reassigned labs only once. A transfer counts as recovered after an accepted result.
5. The next intervention depends on the new evidence. When the instruments agree, ask teams to vote, then test a changed clue. A contradicted prediction must be revisited before the comparison. Peer matching uses verified team responses.

## One-minute test

Open [both screens](https://firefly-lab.serverpod.space/?demo=1), release the pendulum and return the timer. A simulated Team 2 outage opens the review automatically. Review the recipient and preserved observation. Approve the handoff and compare the three frames. Tap a planet to vote. A contradictory vote activates a question. Correct the prediction and complete both changed cases before the guided reveal.

In a hosted room, **Ask director** supports typed instructions and optional voice. An independent built-in monitor flags delayed work after a minute if an accepted report exists and the task is still needed. It cannot tell a broken device from a slow response. Confirm with the group, approve a handoff or wait another 90 seconds. Disputed trials get a repeat proposal. Actions are checked against the current room revision.

## Try a real disruption

![A corrected answer after a director hint](checkpoint.png)

1. Host 50 students across ten phones. Keep the host's screen separate from the read-only projector.
2. Let Team 1 join and submit a timer. Ask a judge to choose two other teams that have lost their devices. No device settings need to change.
3. Select **Ask director**. Type or dictate “Teams two and four have lost their phones”. Review the transcript if you used voice. Choose the optional free OpenRouter route for the model-assisted plan.
4. Review the tool label, the assignments and the number of protected reports. Approve the handoff. The new owners can open tasks on joined devices or receive replacement QRs. The earlier tickets are stale.
5. Have the replacement teams return valid observations. The tracker verifies their arrival. Try a conflicting team vote after both clues are in. An automatic class question targets timing or orbit evidence if there is no manually chosen question. Changing the vote updates the class status. No external model request is made in this automatic step.

## What actually runs

* Every new room revision triggers deterministic analysis of evidence, workload, survey coverage, disputes and collective votes. A local Bayesian model classifies teaching focus. The local instruction parser handles a limited set of English and Hindi commands. It is possible to misinterpret a request. Always review the affected teams.
* With OpenRouter selected, the server asks a free tool-capable model for one read-only inspection. It runs the chosen evidence, vote or workload inspector, then sends its restricted result to a second completion for a typed proposal. The model can suggest a handoff, restore, repeat, checkpoint, priority or review. The server checks the team numbers, instrument rules and live revision. An unavailable model or malformed plan falls back visibly to the built-in planner. The model has no authority to unlock a planet.
* A teacher approval commits a deterministic plan against a locked PostgreSQL room. Stale proposals require another review. The director watches replacement assignments and reports which ones pass. It can highlight the highest-value remaining observation and update that priority on later revisions.
* A conflicting vote can trigger a timing, moving-moon or stationary-point question. If a team fixes the timing but its vote still contradicts the sky, the director switches to the remaining clue. A wrong answer earns a hint. The teacher sees corrected responses separately from changes to the planet vote. Measuring learning gains would require an actual classroom study.

### Try two mistakes in one vote

Privately set the destination to Venus. Collect the five-second timer and complete the survey with no movement. Vote for Mars on the team screen. The director will ask about the clock. Change the vote to Earth. The timing now matches, but the director should ask about the stationary light. Select Venus to resolve the discrepancy. Only the teacher can reveal the destination.

## Service setup

The base app works without either credential. To enable a provider in your own project use Serverpod Cloud passwords named `openRouterKey` and `gnaniKey`, or those same keys under `development` in the ignored local server passwords file. Deploy after configuring secrets. Keep keys out of the client, chat, Git, screenshots and command history. Enable only free-only provider accounts with overage billing disabled.

[OpenRouter routing](https://openrouter.ai/docs/guides/routing/provider-selection) uses an ordered list of free options. Firefly requests `scaledown/toolcall:free`, then `google/gemma-4-31b-it:free`, then `openrouter/free`. The request, prompt and completion price ceilings are all zero. Each plan makes up to two requests. The two requests may use different models. The second receives the original instruction and a limited classroom observation. The server accepts one distinct tool call per step and rejects conflicting ones.

Each running server process allows up to twenty model plans and twenty voice requests per UTC day, with four plans and five clips per room. Restarts and multiple instances affect these soft limits. Use provider-side spending limits as well.

[Gnani Prisma transcription](https://docs.gnani.ai/api/STT/speech-to-text) receives only short teacher recordings after an explicit send. The app buffers audio in memory, uses mono PCM16 at 16 kHz, and packages it as WAV on the server. Clips and transcripts are excluded from stored room state. Editing the transcript does not send it to OpenRouter unless the teacher separately chooses that service and requests a plan. External providers may process submitted data under their own terms. Use synthetic scenarios, avoid names and keep student voices out of the recording. Teacher instructions and cloud speech need a network connection. Existing offline QR labs work independently.


### Hindi voice and teacher review

Choose **हिन्दी** for Hindi, **English** for Indian English, or **Auto** for the bilingual setting. Try “टीम दो का फ़ोन बंद है। अब उनका काम कौन करेगा?” Firefly requests verbatim text and supplies the current class’s numbered team names as recognition hints. A classroom with two teams supplies two numbered names in each language. These hints contain no student names.

The review screen keeps the transcript visible. Check the affected team before requesting a plan. An unclear device instruction such as “32 का फ़ोन बंद है” requires a team selection or an edit. Firefly never silently maps 32 to Team 2. An in-range wrong number can still occur. If the model proposes a different set of teams, the server rejects the proposal. The teacher has the final decision.
