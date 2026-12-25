// One disposable, anonymous room. No microphone, camera or model requests.
// Requires Chrome and Playwright. FIREFLY_URL can point at a local ?demo=judge.
const {chromium} = require("playwright");
const assert = require("node:assert/strict");

(async () => {
  const browser = await chromium.launch({channel: "chrome", args: ["--enable-unsafe-swiftshader"]});
  try {
    const p = await browser.newPage({viewport: {width: 1366, height: 860}});
    const tree = () => p.locator("body").ariaSnapshot();
    async function waitFor(pattern) {
      const end = Date.now() + 30000;
      do {
        const current = await tree();
        if (pattern.test(current)) return current;
        await p.waitForTimeout(120);
      } while (Date.now() < end);
      throw Error("Missing " + pattern);
    }
    async function tap(name, role = "button", first = false) {
      const choices = p.getByRole(role, {name});
      const item = first ? choices.first() : choices.last();
      await item.scrollIntoViewIfNeeded();
      await p.waitForTimeout(450);
      await item.click({timeout: 8000});
      await p.waitForTimeout(750);
    }
    await p.goto(process.env.FIREFLY_URL || "https://firefly-lab.serverpod.space/?demo=judge",
      {waitUntil: "domcontentloaded", timeout: 60000});
    await p.locator("flt-semantics-placeholder").dispatchEvent("click", {}, {timeout: 60000});
    await tap(/Start guided/);
    await tap(/Release pendulum/);
    await tap(/Send reading/);
    const disrupted = await waitFor(/Approve handoff/);
    assert.match(disrupted, /Parallel Universes/i);
    assert.doesNotMatch(disrupted, /Next frame|Reveal planet/i);
    await tap(/Pause/);
    assert.doesNotMatch(await tree(), /Next frame/);
    await tap(/Review recovery/);
    await tap(/Approve handoff/);
    await waitFor(/now has the sky survey/);
    await tap(/inject a bad reading/);
    await tap(/Retry sky survey/);
    await tap(/Next frame/);
    await tap(/Next frame/);
    const observation = await waitFor(/Frame 3 of 3/);
    await tap(observation.includes("72%") ? /Moving object/ : /No movement/);
    const evidence = await waitFor(/Light your star/);
    const slow = evidence.includes("8 s ·"), moon = evidence.includes("Moon detected");
    const planet = (long, satellite) =>
      new RegExp("^" + (long ? (satellite ? "Mars" : "Mercury") : (satellite ? "Earth" : "Venus")));
    const initial = planet(slow, moon);
    await tap(initial);
    await tap(initial);
    const both = await waitFor(/2 \/ 2 stars lit/);
    assert.doesNotMatch(both, /REVEAL PLANET/);
    await tap(initial);
    await waitFor(/Keep the two worlds/);
    await tap(initial);
    await waitFor(/ask for help/);
    await tap(/^Team 1$/, "checkbox");
    await tap(planet(!slow, moon));
    await waitFor(/comparison verified/);
    await tap(/^Team 2$/, "checkbox");
    await waitFor(/Explain the unchanged clue to Team 1/);
    await tap(planet(slow, !moon));
    await waitFor(/Objective met/);
    await tap(initial, "button", true);
    await waitFor(/MISSION DEBRIEF/);
    await tap(/Home/);
    console.log("PASS guided rescue, disputed result, two votes, hint, peer and reveal");
  } finally {
    await browser.close();
  }
})().catch(e => { console.error(e.message); process.exitCode = 1; });
