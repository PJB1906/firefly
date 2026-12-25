// Independent Chrome contexts. Only the test student context loses network access.
// Run LIVE=1 node tool/blackout.cjs with Playwright and Chrome installed.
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
          : { width: 1440, height: 1060 },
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
    await click(h,/Live Blackout/);

    await seen(h, /Mission control/);
    const code = (await tree(h)).match(/button "([A-Z2-9]{7})"/)[1];
    await init(s, "student");
    await click(s, /Join a team/);
    const box = label(s, /Room code/, "textbox");
    await box.click({ force: true });
    await sleep(500);
    await s.keyboard.type(code, { delay: 60 });
    await click(s,/Join mission/);await seen(s,/Open lab/);
    await seen(h,/Connected/);await click(h,/Autopilot/,'switch');await sleep(900);
    const shot=async(name)=>{await sleep(700);console.log(name)};
    await shot('connected150');
    await s.context().setOffline(true);
    await seen(h,/No signal for/,36000);await seen(h,/Approve handoff/,32000);
    await shot('gap150');console.log('PASS lost');
    await label(h,/Approve handoff/).scrollIntoViewIfNeeded();await shot('plan150');
    await s.context().setOffline(false);
    await seen(s,/Open lab/);for(let i=0;i<24;i++){await sleep(800);if(!/Approve handoff/.test(await tree(h)))break}
    if(/Approve handoff|No signal for/.test(await tree(h)))throw Error('plan not withdrawn');
    await shot('back150');console.log('PASS withdrawn');
    await click(h,/End class/);await click(h,/End and delete/);await seen(h,/Host a class/);await sleep(600);
    await click(h,/The Last Drop/);await seen(h,/Run survey 1/);await sleep(1400);
    for(let i=1;i<=6;i++){await click(h,new RegExp('Run survey '+i));await sleep(1300)}
    await seen(h,/Approve recheck/);await label(h,/Approve recheck/).scrollIntoViewIfNeeded();await shot('water150');
    await click(h,/Approve recheck/);await seen(h,/Run survey 5/);await click(h,/Run survey 5/);await seen(h,/Choose a site/);
    for(let site of ['Spring','River','Pond']){await click(h,new RegExp('^'+site));await sleep(1400);if(/investigate next/.test(await tree(h)))break}
    await seen(h,/investigate next/);await shot('solved150');console.log('PASS water');
   }catch(e){console.log('Stage failed',e.name);process.exitCode=1}
 finally{try{if(/End class/.test(await tree(h))){await click(h,/End class/);await click(h,/End and delete/);await sleep(900)}}finally{await b.close()}}
})();
