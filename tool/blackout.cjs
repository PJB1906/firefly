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
    await click(h,/Rescue a classroom/);await seen(h,/Start guided/);await sleep(700);
    await click(h,/Host live/);
    await seen(h,/Mission control/);
    const code=(await tree(h)).match(/button "([A-Z2-9]{7})"/)[1];
    await init(s,"student");await click(s,/Join a team/);
    await label(s,/Room code/,"textbox").click({force:true});await sleep(500);await s.keyboard.type(code,{delay:60});await click(s,/Join mission/);await seen(s,/Open lab/);
    const shot=async(name,p=h)=>{await sleep(720);console.log(name)};
    await seen(h,/Connected/);await click(h,/Autopilot/,'switch');await seen(h,/Set multiple/);await shot('connected16');
    await s.context().setOffline(true);await seen(h,/No signal for/,38000);await seen(h,/Approve handoff/,24000);await label(h,/Approve handoff/).scrollIntoViewIfNeeded();await shot('plan16');
    await click(h,/Devices, model/);await sleep(450);await click(h,/Protect a team/);await sleep(650);await click(h,/^Team 3$/);await seen(h,/extra work . 3/);await seen(h,/Approve handoff/);await label(h,/Approve handoff/).scrollIntoViewIfNeeded();await shot('protect16');
    await s.context().setOffline(false);for(let i=0;i<25;i++){await sleep(800);if(!/Approve handoff|No signal for/.test(await tree(h)))break}
    if(/Approve handoff|No signal for/.test(await tree(h)))throw Error('not withdrawn');
    await shot('withdraw16');console.log('PASS withdrawn');
    await click(s,/Open lab/);await click(s,/Release pendulum/);await seen(s,/Send reading/);const slow=/Send reading.*8 s/.test(await tree(s));await click(s,/Send reading/);await seen(h,/2 possible worlds/);
    await s.mouse.move(220,365);await s.mouse.wheel(0,-3000);await sleep(850);await click(s,/crew relay/i);await seen(s,/Operator/i);await shot('roles16',s);
    for(const [i,re] of [/^Release$/,/Swing time/,/Record seconds/,/^No, two worlds/,/Moon movement/].entries()){if(i===2){
        const input=s.getByRole('textbox',{name:'123'}).first();
        await input.scrollIntoViewIfNeeded();
        await input.click({force:true});
        await sleep(400);
        await s.keyboard.type(slow?'8':'5');
        await sleep(400);
      }
      await click(s,re);await sleep(1200);await shot('role'+i,s)}
    await seen(h,/5 \/ 30/);console.log('PASS roles');await h.mouse.move(400,475);await h.mouse.wheel(0,-5000);await sleep(900);await click(h,/mission replay/i);await shot('replay16');await click(h,/Mission theatre/);await shot('theatre16');await h.mouse.click(45,44);await sleep(800);if(!/End class/.test(await tree(h))){await h.getByRole('button').first().click({force:true});await sleep(900)}
  }catch(e){console.log('Failed',e.message.slice(0,120));process.exitCode=1}
 finally{try{if(/End class/.test(await tree(h))){await click(h,/End class/);await click(h,/End and delete/);await sleep(900)}}finally{await b.close()}}
})();
