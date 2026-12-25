// Each visit uses a clean browser context. No rooms are created.
const { chromium } = require('playwright');
(async () => {
  const browser = await chromium.launch({channel:'chrome', args:['--enable-unsafe-swiftshader']});
  try {
    console.log('visit,html_ms,paint_ms,judge_ready_ms');
    const visits = Number(process.env.FIREFLY_VISITS || 20);
    if (!Number.isInteger(visits) || visits < 1 || visits > 20) {
      throw Error('Choose between 1 and 20 clean visits.');
    }
    for (let i=1;i<=visits;i++) {
      const ctx=await browser.newContext({viewport:{width:390,height:844}});
      try {
        const p=await ctx.newPage();
        const start=performance.now();
        await p.goto(process.env.FIREFLY_URL||'https://firefly-lab.serverpod.space/?demo=judge',{waitUntil:'domcontentloaded',timeout:60000});
        const html=Math.round(performance.now()-start);
        await p.locator('flt-semantics-placeholder').dispatchEvent('click',{},{timeout:45000});
        await p.getByRole('button',{name:'Start guided challenge'}).waitFor({timeout:30000});
        const ready=Math.round(performance.now()-start);
        const paint=await p.evaluate(()=>Math.round(performance.getEntriesByName('first-contentful-paint')[0]?.startTime||0));
        console.log([i,html,paint,ready].join(','));
      } catch(e) {console.log(i+',,,failed');}
      finally {await ctx.close();}
    }
  } finally {await browser.close();}
})().catch(e=>{console.error(e.message);process.exitCode=1});
