# Claude in Flight Director

In [the six-team challenge](https://firefly-lab.serverpod.space/?demo=challenge), choose **Ask director**. Select an example, then **Claude · auto**. Preview the model for free. Only the **1 paid call** button can request a paid review. The next review starts on Built-in, including after failure. Approving a handoff is a separate teacher decision.

| Example | Server choice |
|---|---|
| Team 2 lost its phone | Haiku 4.5 |
| Teams 2 and 4 offline. Protect team 6. 45 seconds left. | Sonnet 4.6 |

The [shared parser](../firefly_core/lib/brief.dart) uses Sonnet for multiple failed teams, or one failure with both a protected team and a time limit. Other eligible requests use Haiku. The server recomputes the choice from the text. A client cannot force a specific paid model. Choose Built-in to run the entire mission without an external planner.

The hosted 2.1 check used one real request per example. Both returned a proposal. The second kept Team 6 free, routed the work to Teams 1 and 3 and verified both replacement reports after approval. These two observations establish that routing worked. They cannot tell us whether Sonnet improves outcomes.

## One teaching preference on 3.0

Six simulated teams shared a room. Only Team 1 was connected. The teacher asked for Team 2’s lab to stay with a helper using the same instrument, even if it required a QR. Without sharing, the lab was stranded.

| Route | Preferred objective | Proposed helper | Time to proposal |
| --- | --- | --- | --- |
| Built-in | Automatic | Team 1, online | 468 ms |
| Claude Haiku 4.5 | Familiar instrument | Team 4, QR | 2,742 ms |
| Free OpenRouter | Familiar instrument | Team 4, QR | 11,175 ms |

The model selects a bounded preference. Serverpod computes and checks the actual assignment. Neither model could approve the move. One request per route shows a change in behaviour on this example. It cannot rank providers in general. Sonnet was not called again for 3.0.

From firefly_server run `dart run tool/preference.dart` for the baseline. Add `--free` to include OpenRouter. Only add `--one-paid-review` to deliberately spend one Claude review. The tool creates and closes a live test room.

## Earlier two-step comparison

[Case timings and sources](director-comparison.csv) · [Exact synthetic instructions and assertions](../firefly_server/tool/compare.dart)

| Route | Correct model-assisted outcomes | Built-in fallbacks | Median for the six tasks |
|---|---:|---:|---:|
| Claude Haiku 4.5 | 6/6 | 0 | 1.475 s |
| Claude Sonnet 4.6 | 6/6 | 0 | 2.981 s |
| Free OpenRouter | 4/6 | 2 | 9.861 s |
| Built-in only | No external model | None | 2 ms locally |

The six tasks covered device loss in English, Hindi and Hinglish, two failed phones with a deadline, a moon quiz and a request for the next observation. The assertions checked the intervention, selected topic where specified, lab count, affected labs and eligible recipients. Two extra instructions with ambiguous or negated language stopped before inference. They are excluded from the model totals. OpenRouter omitted the required tool call on the two-device case and timed out on the time-pressure case. Both fell back to correct built-in plans. All four routes passed all eight end-to-end assertions.

One run per task, no speech samples or real students. Both Claude models ran through local server code with a six-team fixture. OpenRouter used the existing hosted Firefly API with an equivalent six-team room. Its time includes network and server overhead. The route medians include fallbacks. The comparison does not isolate provider processing time. A correct outcome includes deterministic interpretation, constraint checks and route calculation. It does not establish general model accuracy.

## Cost controls

The original comparison used two model requests per task, one to choose an inspection and one to propose an action. It used 12 Messages calls per Claude model. The classroom version now picks the inspection locally and requests a proposal once. A separate browser check used one additional Haiku call, saw a Team 2 recovery proposal, then verified that revising the instruction returned to Built-in. The two-step medians above are not measurements of the single-call version. No cost estimate is inferred from request count.

- Only `claude-haiku-4-5-20251001` and `claude-sonnet-4-6` are accepted by the direct Anthropic integration. No client-supplied URLs or arbitrary model IDs.
- The normal app permits at most one direct Claude request per explicit review. Output is capped at 384 tokens. Invalid requests, unavailable trials and impossible transfers are checked before spending. There is no paid retry or automatic escalation to Sonnet.
- [Database reservations](../firefly_server/lib/src/director/budget.dart) cap all hosted Claude attempts at two per room, six per UTC day and 30 total. Sonnet also has sublimits of one per UTC day and five total. There is a five-second interval across all rooms. Failed attempts consume reservations. A database transaction serializes bookings before any paid request. Restarting the server or deleting a classroom leaves the reservations intact.
- Background updates, votes, Autopilot and model previews spend no Claude credits. If a reservation fails or the provider is unavailable, the built-in planner can still propose a safe action. These are application limits on attempts. Other applications, standalone benchmarks and separate databases do not share the ledger. Total limits have no scheduled reset.
- Leave personal data out of instructions. Reviewed text and a limited projection of classroom state go to the selected model. Raw microphone audio, room credentials, assignment tickets and the hidden target are excluded. The ledger retains the internal mission ID, timestamp and whether Sonnet was selected. It stores no transcript.

## Windows setup

Run these from the repository root. Save only when first setting or rotating the key. The masked prompt stores a Windows user-encrypted file under `%LOCALAPPDATA%\Firefly\anthropic.dpapi`. Processes with access to the same Windows account can decrypt it. Never put the key in a Flutter build, chat, source file or command argument.

```powershell
./tool/claude.ps1 Save
dart run tool/web.dart
./tool/claude.ps1 Server
```

The separate local Serverpod instance uses ports 8170–8173 and its own development database. Start it once, then visit [the local challenge](http://localhost:8172/?demo=challenge). The Claude route requires a loopback development request or production mode, and the Serverpod secret `anthropicKey`. No Anthropic secret is required for free planning or automated tests. The locally configured server does not inherit the hosted Gnani or OpenRouter credentials.

For free local checks, run `dart run tool/compare.dart local` from firefly_server. The free hosted comparison uses `dart run tool/compare.dart free` and consumes free request quota. For manual paid comparisons the Windows helper accepts Haiku or Sonnet with an explicit `-UseCredits` switch. This is a separate six-review test process. Adding `-TwoStep` reproduces the original two-request protocol and can double calls. Neither paid comparison runs in CI.

[Anthropic model lifecycle](https://platform.claude.com/docs/en/about-claude/model-deprecations) · [Tool choice](https://platform.claude.com/docs/en/agents-and-tools/tool-use/define-tools) · [Windows secret storage](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/convertfrom-securestring)
