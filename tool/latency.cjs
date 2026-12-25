// End-to-end classroom benchmark. Run with Chrome and Playwright installed.
// Set LIVE=1 for the public app or FIREFLY_URL for a local build.
// Measures pointerdown through the next frame after a teacher accessibility
// update. This cannot measure LCD scanout or guarantee latency on other networks.
const { chromium } = require("playwright");
(async () => {
  const b = await chromium.launch({
    channel: "chrome",
    headless: true,
    args: [
      "--enable-unsafe-swiftshader",
      "--disable-background-timer-throttling",
      "--disable-renderer-backgrounding",
      "--disable-backgrounding-occluded-windows",
    ],
  });
  const f = async (n) => {
    const ctx = await b.newContext({
      viewport:
        n == "student"
          ? { width: 390, height: 844 }
          : { width: 1366, height: 768 },
    });
    return ctx.newPage();
  };
  const h = await f("host"),
    s = await f("student");
  const sleep = (t) => new Promise((r) => setTimeout(r, t)),
    tree = (p) => p.locator("body").ariaSnapshot();
  const label = (p, n, role = "button") =>
    p.getByRole(role, { name: n }).last();
  const seen = async (p, re, ms = 24000) => {
    let start = performance.now();
    do {
      if (re.test(await tree(p))) return performance.now();
      await sleep(35);
    } while (performance.now() - start < ms);
    throw Error("missing " + re);
  };
  const click = async (p, re, role = "button") => {
    const el = label(p, re, role);
    await el.waitFor({ timeout: 13000 });
    await el.scrollIntoViewIfNeeded({ timeout: 3500 });
    await sleep(550);
    const x = performance.now();
    await el.click({ force: true, timeout: 3500 });
    return x;
  };
  const timed = async (p, button, other, change, tag) => {
    const t = await click(p, button);
    const end = await seen(other, change);
    console.log(tag, Math.round(end - t), "ms");
    await sleep(620);
  };
  const init = async (p, k) => {
    const t = performance.now();
    const res = await p.goto(
      process.env.FIREFLY_URL ||
        (process.env.LIVE
          ? "https://firefly-lab.serverpod.space/"
          : "http://127.0.0.1:8592/"),
      { waitUntil: "domcontentloaded", timeout: 49000 },
    );
    await p
      .locator("flutter-view")
      .waitFor({ state: "attached", timeout: 60000 });
    await p
      .locator("flt-semantics-placeholder")
      .dispatchEvent("click", {}, { timeout: 10000 });
    const v = await seen(p, /Host a class/);
    console.log(
      k,
      res.status(),
      "Fresh to home labels",
      Math.round(v - t),
      "ms",
    );
    await sleep(1800);
  };
  try {
    await init(h, "teacher");
    await click(h, /Host a class/);
    await click(h, /Launch classroom/);
    await seen(h, /Mission control/);
    const code = (await tree(h)).match(/button "([A-Z2-9]{7})"/)[1];
    await init(s, "student");
    await click(s, /Join a team/);
    const box = label(s, /Room code/, "textbox");
    await box.click({ force: true });
    await sleep(500);
    await s.keyboard.type(code, { delay: 60 });
    await timed(s, /Join mission/, h, /Connected/, "Join at host");
    await seen(s, /Open lab/);
    await s.mouse.move(200, 450);
    await s.mouse.wheel(0, 870);
    await sleep(800);
    await click(s, /Open lab/);
    await click(s, /Release pendulum/);
    await seen(s, /Send reading/);
    const slow = /Send reading.*8 s/.test(await tree(s));
    await timed(
      s,
      /Send reading/,
      h,
      /2 possible worlds/,
      "First report at host",
    );
    await click(h, /Ask director/);
    await click(h, /Team 2 lost its phone/, "checkbox");
    await click(h, /Review plan/);
    await seen(h, /Approve handoff/);
    await timed(
      h,
      /Approve handoff/,
      s,
      /Phones unavailable|Open lab/,
      "Handoff at team",
    );
    await seen(s, /Open lab/);
    await s.mouse.wheel(0, 1300);
    await sleep(870);
    await click(s, /Open lab/);
    await click(s, /Next frame/);
    await click(s, /Next frame/);
    const moon = (await tree(s)).includes("72%");
    await timed(
      s,
      moon ? /Moving object/ : /No movement/,
      h,
      /Evidence complete/,
      "Final report at host",
    );
    const right = slow ? (moon ? "Mars" : "Mercury") : moon ? "Earth" : "Venus";
    const wrong = slow ? (moon ? "Mercury" : "Mars") : moon ? "Venus" : "Earth";
    const times = [];
    await s.evaluate(() => {
      document.addEventListener(
        "pointerdown",
        () => {
          window.down = performance.timeOrigin + performance.now();
        },
        true,
      );
    });
    await h.evaluate(() => {
      const v = document.querySelector("flutter-view");
      const roots = [document, v.shadowRoot].filter(Boolean);
      window.hits = [];
      function read() {
        const now = performance.timeOrigin + performance.now();
        const text = roots
          .map((root) =>
            Array.from(root.querySelectorAll("flt-semantics"))
              .map((el) => el.getAttribute("aria-label") || el.innerText || "")
              .join(" "),
          )
          .join(" ");
        let next = text.includes("Votes to review")
          ? 1
          : text.includes("Votes now fit both clues")
            ? 2
            : 0;
        if (next && window.last != next) {
          const hit = { next, now };
          window.hits.push(hit);
          requestAnimationFrame(() => {
            hit.frame = performance.timeOrigin + performance.now();
          });
        }
        window.last = next;
      }
      const ob = new MutationObserver(read);
      for (const r of roots)
        ob.observe(r, {
          subtree: true,
          childList: true,
          attributes: true,
          characterData: true,
        });
      read();
    });

    const samples = Number(process.env.SAMPLES || 20);
    if (![20, 200].includes(samples)) throw Error("Use 20 or 200 samples");
    for (let i = 0; i < samples; i++) {
      await s.mouse.move(154, 529);
      await s.mouse.wheel(0, 3000);
      await sleep(660);
      const planet = i % 2 ? right : wrong;
      await click(s, new RegExp("^" + planet));
      await sleep(250);
      const before = await tree(h);
      if (
        (i % 2 === 1 && !before.includes("Votes to review")) ||
        (i % 2 === 0 && before.includes("Votes to review"))
      )
        throw Error("Stale screen before sending vote");
      const send = label(s, i === 0 ? /Send vote/ : /Update vote/);
      await send.scrollIntoViewIfNeeded();
      await sleep(450);
      const box = await send.boundingBox();
      const idx = await h.evaluate(() => window.hits.length);
      await s.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
      const down = await s.evaluate(() => window.down);
      await h.waitForFunction(
        ([idx, expect]) =>
          window.hits.slice(idx).some((x) => x.next === expect && x.frame),
        [idx, i % 2 ? 2 : 1],
        { timeout: 9500, polling: 55 },
      );
      const hit = await h.evaluate(
        ([idx, expect]) =>
          window.hits.slice(idx).find((x) => x.next === expect),
        [idx, i % 2 ? 2 : 1],
      );
      const ms = Math.round(hit.frame - down);
      times.push(ms);
      console.log("sample", i + 1, "to next frame", ms, "ms");
      await sleep(250);
    }
    await seen(h, /Resolved · votes match both clues/);
    times.sort((a, b) => a - b);
    console.log(
      samples + " visible changes median",
      (times[samples / 2 - 1] + times[samples / 2]) / 2,
      "under 1s",
      times.filter((t) => t < 1000).length,
    );
    await h.mouse.move(380, 398);
    await h.mouse.wheel(0, 1800);
    await sleep(880);
    await click(h, /Record offline vote/);
    await click(h, /Team 2/, "checkbox");
    await click(h, new RegExp("^" + right));
    await click(h, /Light star/);
    await seen(h, /All votes received/);
    await click(h, new RegExp("^" + right));
    await click(h,/Reveal planet/);
    await seen(h,/Skip remaining checks/);
    await timed(
      h,
      /Reveal early/,
      s,
      /COORDINATES RECOVERED|Skip animation|LANDFALL CONFIRMED/,
      "Reveal at team",
    );
    await seen(h, /Mission debrief|MISSION DEBRIEF/);
    await click(h, /End class/);
    await click(h, /End and delete/);
    await seen(s, /Host a class/);
    console.log("PASS ended");
  } catch (e) {
    console.error(e.message.slice(0, 175));
    process.exitCode = 1;
    try {
      await h.keyboard.press("Escape");
      await click(h, /End class/);
      await click(h, /End and delete/);
    } catch {
      console.error("Room cleanup could not be confirmed");
    }
  } finally {
    await b.close();
  }
})();
