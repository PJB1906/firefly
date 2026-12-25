// Run with Chrome and Playwright against a built web app. No rooms or model calls.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const base = process.env.FIREFLY_URL || 'https://firefly-lab.serverpod.space/';

(async () => {
  const browser = await chromium.launch({channel: 'chrome', args: ['--enable-unsafe-swiftshader']});
  try {
    for (const [width, height] of [[320,568],[390,844],[844,390],[768,1024],[1440,800],[1912,913]]) {
      const mobile = width < 1000;
      const page = await browser.newPage({
        viewport: {width, height}, isMobile: mobile, hasTouch: mobile,
        reducedMotion: width === 320 ? 'reduce' : 'no-preference'
      });
      // Hold the engine until the loading controls have been exercised.
      let resume;
      const gate = new Promise(resolve => {resume = resolve});
      await page.route('**/flutter_bootstrap.js*', async route => {
        if(width !== 390) return route.fulfill({body:'',contentType:'application/javascript'});
        await gate;
        return route.continue();
      });
      const errors = [];
      page.on('pageerror', error => errors.push(error.message));
      await page.goto(base, {waitUntil:'domcontentloaded'});
      await page.locator('#start .more').waitFor({timeout:10000});
      await page.evaluate(async () => {
        const image = new Image();
        image.src = 'expedition.webp';
        await Promise.all([image.decode(), document.fonts.ready]);
      });
      const fits = async () => {
        const [x,y] = await page.locator('#start').evaluate(el =>
          [el.scrollWidth - el.clientWidth, el.scrollHeight - el.clientHeight]);
        assert.deepEqual([x,y],[0,0], 'Overflow at '+width+' by '+height+' ('+x+', '+y+')');
      };
      const press = selector => mobile ? page.tap(selector) : page.click(selector);
      await fits();
      await press('.more');
      await press('[data-id="arena"]');
      assert.equal(new URL(page.url()).search, '?demo=arena');
      await fits();
      await press('.restore');
      await press('.main');
      assert.equal(new URL(page.url()).search, '?demo=judge');
      await fits();
      resume();
      if (width === 390) {
        await page.waitForSelector('#start', {state:'detached',timeout:60000});
        await page.locator('flt-semantics-placeholder').dispatchEvent('click',{timeout:20000});
        await page.getByRole('button',{name:'Start guided challenge'}).waitFor();
      }
      assert.deepEqual(errors, []);
      await page.close();
      console.log('PASS', width, height, width===390?'including Flutter handoff':'');
    }
  } finally {await browser.close();}
})().catch(error=>{console.error(error); process.exitCode=1});
