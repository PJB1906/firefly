# Claude in Flight Director

Open [the private laptop challenge](http://localhost:8172/?demo=challenge) and choose **Ask director**. Enter the issue, choose Haiku or Sonnet, then press the button that says **1 paid call**. Each review starts on Built-in. Revisions, votes, retries of a lab and Autopilot do not invoke Claude. The model selection resets after a paid request, including a failed request. A teacher must still approve any handoff.

**Use Haiku for an occasional second opinion.** The built-in planner covered all six scripted tasks. Neither paid model won on task completion. Haiku returned valid proposals faster than Sonnet in this small exercise. We have no evidence here that Sonnet improves the outcome. Keep Sonnet for cases where a teacher specifically wants to try it.

## Measured comparison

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

The original comparison used two model requests per task, one to choose an inspection and one to propose an action. It used 12 Messages calls per Claude model. The classroom version now picks the inspection locally and requests a proposal once. A separate browser check used one additional Haiku call, saw a Team 2 recovery proposal, then verified that revising the instruction returned to Built-in. The two-step medians above are not measurements of the single-call version. The single-call Sonnet path was verified with a mock transport. No cost estimate is inferred from request count.

- Only `claude-haiku-4-5-20251001` and `claude-sonnet-4-6` are accepted by the direct Anthropic integration. No client-supplied URLs or arbitrary model IDs.
- The normal app permits at most one direct Claude request per explicit review. Output is capped at 384 tokens. Invalid requests, unavailable trials and impossible transfers are checked before spending. There is no paid retry or automatic escalation to Sonnet.
- Both Claude models share soft limits of two reviews per room and six per server process per UTC day, with a minimum three-second interval. Restarts and multiple processes affect these limits. Use an Anthropic workspace spending limit for a billing cap.
- Leave personal data out of instructions. Reviewed text and a limited projection of classroom state go to the selected model. Raw microphone audio, room credentials, assignment tickets and the hidden target are excluded. Public rooms do not get Claude by default.

## Windows setup

Run these from the repository root. Save only when first setting or rotating the key. The masked prompt stores a Windows user-encrypted file under `%LOCALAPPDATA%\Firefly\anthropic.dpapi`. Processes with access to the same Windows account can decrypt it. Never put the key in a Flutter build, chat, source file or command argument.

```powershell
./tool/claude.ps1 Save
dart run tool/web.dart
./tool/claude.ps1 Server
```

The separate local Serverpod instance uses ports 8170–8173 and its own development database. Start it once, then visit the laptop link above. The Claude route requires a local development request or a room expressly enrolled by the operator via the Serverpod secrets `anthropicRoom` and `anthropicKey`. No Anthropic secret is required for free planning or automated tests. The locally configured server does not inherit the hosted Gnani or OpenRouter credentials.

For free local checks, run `dart run tool/compare.dart local` from firefly_server. The free hosted comparison uses `dart run tool/compare.dart free` and consumes free request quota. For manual paid comparisons the Windows helper accepts Haiku or Sonnet with an explicit `-UseCredits` switch. This is a separate six-review test process. Adding `-TwoStep` reproduces the original two-request protocol and can double calls. Neither paid comparison runs in CI.

[Anthropic model lifecycle](https://platform.claude.com/docs/en/about-claude/model-deprecations) · [Tool choice](https://platform.claude.com/docs/en/agents-and-tools/tool-use/define-tools) · [Windows secret storage](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/convertfrom-securestring)
