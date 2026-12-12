const {chromium}=require("playwright");
const assert=require("node:assert/strict");
(async()=>{
 const browser=await chromium.launch({channel:"msedge",headless:true});
 try {
  const p=await browser.newPage();
  p.setDefaultTimeout(3500);
  const errors=[];
  p.on("pageerror",err=>errors.push(err.message));
  const home="http://127.0.0.1:18746/";
  await p.route("**/*",r=>r.request().url().startsWith(home)?r.continue():r.abort());
  assert.equal((await p.request.get(home+"server.py")).status(),404);
  await p.goto(home);
  const add=async url=>{await p.fill("#url",url);await p.click(".primary")};
  await add("https://youtube.com.evil/watch?v=abcdefghijk");
  assert.equal(await p.locator("iframe").count(),0);
  await add("https://youtu.be/abcdefghijk?si=test");
  assert.equal(await p.getAttribute("iframe","src"),"https://www.youtube-nocookie.com/embed/abcdefghijk");
  await add("https://www.youtube.com/playlist?list=PL123");
  assert.match(await p.getAttribute("iframe","src"),/videoseries\?list=PL123$/);
  await p.click("#next");
  assert.match(await p.getAttribute("#open","href"),/abcdefghijk$/);
  await p.locator(".row:nth-child(2) button:nth-child(2)").click();
  await p.click("#stop");
  await p.reload();
  assert.equal(await p.locator("iframe").count(),0);
  assert.equal(await p.locator(".row").count(),2);
  await p.locator(".row button").first().click();
  for(const width of [360,820,1024,1440]){
   await p.setViewportSize({width,height:800});
   const rect=await p.locator("iframe").boundingBox();
   assert(rect.height>=200 && rect.width>=200);
   assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
  }
  const frame = await p.locator("iframe").elementHandle();
  await p.keyboard.press("m");
  assert(await p.locator("aside").isHidden());
  assert(await frame.evaluate(f=>f.isConnected));
  await p.setViewportSize({width:360,height:600});
  assert((await p.locator("iframe").boundingBox()).height>=200);
  await p.keyboard.press("]");
  assert.match(await p.getAttribute("iframe","src"),/videoseries/);
  await p.keyboard.press("[");
  await p.keyboard.press("/");
  assert(await p.locator("#url").evaluate(f=>f===document.activeElement));
  await p.keyboard.type("ms[]");
  assert.equal(await p.locator("iframe").count(),1);
  assert(await p.locator("aside").isVisible());
  await p.locator("#mini").focus();
  await p.keyboard.press("s");
  assert.equal(await p.locator("iframe").count(),0);
  await p.locator(".row button").first().click();
  await p.locator(".row button:last-child").first().click();
  assert.equal(await p.locator(".row").count(),1);
  assert.equal(await p.locator("iframe").count(),0);
  assert.deepEqual(errors,[]);
  console.log("MRF Music offline browser tests passed");
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
