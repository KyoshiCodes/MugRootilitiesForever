"use strict";
const el = id => document.getElementById(id);
const key = "mrf.music.v1";
function parse(raw, label) {
  const u = new URL(raw);
  if (u.protocol !== "https:" || u.username || u.password || u.port) throw Error();
  const host = u.hostname.replace(/^www\./, "");
  let video, list;
  if (host === "youtu.be") video = u.pathname.slice(1);
  else if (["youtube.com","music.youtube.com","m.youtube.com"].includes(host)) {
    if (u.pathname === "/watch") video = u.searchParams.get("v");
    if (u.pathname === "/playlist") list = u.searchParams.get("list");
    if (u.pathname.startsWith("/shorts/")) video = u.pathname.slice(8);
  }
  if (video && /^[\w-]{11}$/.test(video)) {
    return {name:label.trim() || video,url:"https://www.youtube.com/watch?v="+video,embed:video};
  }
  if (list && /^[\w-]{2,100}$/.test(list)) {
    return {name:label.trim() || "Playlist "+list,url:"https://www.youtube.com/playlist?list="+list,embed:"videoseries?list="+list};
  }
  throw Error();
}
let library = [], active = null;
const idle = el("screen").firstElementChild;
const message = text => el("message").textContent = text;
try {
  library = JSON.parse(localStorage.getItem(key) || "[]").slice(0,50).map(t => parse(t.url,t.name));
} catch { message("Saved library unavailable in this browser."); }
function save() {
  try { localStorage.setItem(key,JSON.stringify(library)); }
  catch { message("Storage unavailable. Changes will last only until you reload."); }
}
function draw() {
  el("count").textContent = library.length+" / 50";
  el("list").replaceChildren();
  if (!library.length) el("list").textContent = "Your saved links will appear here.";
  library.forEach((item,i) => {
    const row = document.createElement("div");
    row.className = "row";
    function button(text, hint, action) {
      const b = document.createElement("button");
      b.textContent = text;
      b.title = hint;
      b.setAttribute("aria-label",hint);
      b.onclick = action;
      row.append(b);
      return b;
    }
    button(item.name,"Load "+item.name,()=>load(item)).setAttribute("aria-current",String(active===item));
    button("↑","Move up "+item.name,()=>{
      library.splice(i,1); library.splice(i-1,0,item); save(); draw();
    }).disabled = i===0;
    button("×","Remove "+item.name,()=>{
      library.splice(i,1);
      if (item===active) stopPlayer();
      el("url").value = item.url;
      el("name").value = item.name;
      message("Removed. Use Load & save to restore.");
      save(); draw();
    });
    el("list").append(row);
  });
  for (const id of ["copy","stop","back","next"]) el(id).disabled = !active;
  el("back").disabled = el("next").disabled = !active || library.length<2;
  el("open").hidden = !active;
  el("title").textContent = active ? active.name : "Player idle";
}
function load(item) {
  active = item;
  const frame = document.createElement("iframe");
  frame.src = "https://www.youtube-nocookie.com/embed/"+item.embed;
  frame.title = "YouTube • "+item.name;
  frame.allow = "encrypted-media; picture-in-picture; fullscreen";
  frame.referrerPolicy = "strict-origin-when-cross-origin";
  el("screen").replaceChildren(frame);
  el("open").href = item.url;
  message("Press play in the YouTube player. Use its controls for playlists.");
  draw();
}
function stopPlayer() {
  active = null;
  el("screen").replaceChildren(idle);
  message("Playback stopped.");
  draw();
}
document.querySelector("form").onsubmit = event => {
  event.preventDefault();
  let item;
  try { item = parse(el("url").value,el("name").value); }
  catch { return message("Enter an HTTPS YouTube video or playlist link."); }
  const old = library.find(t=>t.url===item.url);
  if (!old && library.length>=50) return message("Remove a saved link first. The limit is 50.");
  if (old && !el("name").value.trim()) item.name = old.name;
  library = [item,...library.filter(t=>t!==old)];
  event.target.reset();
  load(item); save();
};
el("stop").onclick = stopPlayer;
el("next").onclick = ()=>load(library[(library.indexOf(active)+1)%library.length]);
el("back").onclick = ()=>load(library[(library.indexOf(active)+library.length-1)%library.length]);
el("copy").onclick = async ()=>{
  const link = active.url;
  try { await navigator.clipboard.writeText(link); message("Copied. Paste into /mrf music to save in WoW."); }
  catch { el("url").value=link; el("url").select(); message("Press Ctrl+C to copy the selected link."); }
};
draw();

function compact(on) {
  document.body.classList.toggle("compact",on);
  el("mini").setAttribute("aria-pressed",String(on));
  el("mini").textContent = on ? "Full library" : "Mini player";
}
// Only prefill a valid link. Require a user action before loading YouTube.
if (location.hash.startsWith("#link=")) {
  const params = new URLSearchParams(location.hash.slice(1));
  history.replaceState(null,"",location.pathname);
  try {
    el("url").value = parse(params.get("link"),"").url;
    message("Link from MRF Companion. Choose Load & save when ready.");
  } catch { message("Check the pasted YouTube link in MRF Companion."); }
}
el("mini").onclick = ()=>compact(!document.body.classList.contains("compact"));
document.addEventListener("keydown",event=>{
  if (event.repeat || event.altKey || event.ctrlKey || event.metaKey ||
      event.target.closest("input,textarea,[contenteditable]")) return;
  const key=event.key.toLowerCase();
  if (key==="/") {
    event.preventDefault();
    compact(false);
    el("url").focus();
    el("url").select();
    return;
  }
  const id=({m:"mini","[":"back","]":"next",s:"stop"})[key];
  if (id && !el(id).disabled) {
    event.preventDefault();
    el(id).click();
  }
});
