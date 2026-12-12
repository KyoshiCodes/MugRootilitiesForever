"""Optional Discord desktop desk. No credentials or Discord content are persisted."""
import json, re, tkinter as tk, webbrowser, urllib.error, urllib.request, urllib.parse
from tkinter import messagebox, ttk
from concurrent.futures import ThreadPoolExecutor
from updates import NoRedirect


def snow(value):
    if not re.fullmatch("[0-9]{15,21}",value):
        raise ValueError("Use a numeric Discord ID.")
    return value


def request(token,method,path,payload=None):
    if not token or token.startswith(("Bot ","Bearer ")):
        raise ValueError("Enter a guild-approved bot token without a prefix.")
    headers={"Authorization":"Bot "+token,"Content-Type":"application/json",
             "User-Agent":"DiscordBot (https://github.com/KyoshiCodes/MugRootilitiesForever, 0.14.0)"}
    req=urllib.request.Request("https://discord.com/api/v10"+path,
            data=json.dumps(payload).encode() if payload else None,headers=headers,method=method)
    with urllib.request.build_opener(NoRedirect()).open(req,timeout=12) as response:
        return json.loads(response.read(2000000) or b"null")


def action(token,guild,channel,op,value="",text="",emoji="",api=request):
    prefix="/guilds/"+snow(guild)
    def get(path): return api(token,"GET",path)
    if op=="Channels":
        channels=get(prefix+"/channels")
        return [(c["id"],("Voice" if c["type"] in (2,13) else "Text")+"  •  "+c["name"]) for c in channels if c["type"] in (0,2,5,13)]
    if op=="Events":
        return [(e["id"],e["scheduled_start_time"]+"  •  "+e["name"]) for e in get(prefix+"/scheduled-events")]
    if op=="Voice":
        state=get(prefix+"/voice-states/"+snow(value))
        cid=state.get("channel_id")
        if not cid: return []
        room=get("/channels/"+snow(cid))
        if room.get("guild_id")!=guild: raise ValueError("Voice channel belongs to another guild.")
        return [(cid,"Voice  •  "+room["name"])]
    if op=="Member":
        m=get(prefix+"/members/"+snow(value))
        return [(value,(m.get("nick") or m["user"]["username"])+"  •  Joined "+str(m.get("joined_at","?")))]
    base="/channels/"+snow(channel)
    ch=get(base)
    if ch.get("guild_id")!=guild or ch.get("id")!=channel or ch["type"] not in (0,5):
        raise ValueError("Choose a text channel in this server. Join voice through Discord.")
    path=base+"/messages"
    if op=="Read":
        return [(m["id"],m["author"]["username"]+"  •  "+(m.get("content") or "[No visible text]")) for m in get(path+"?limit=25")]
    if op=="Send" and 0<len(text.strip())<=2000:
        api(token,"POST",path,{"content":text,"allowed_mentions":{"parse":[]}})
    elif op=="React" and emoji in ("👍","✅","❤️","🎉"):
        api(token,"PUT",path+"/"+snow(value)+"/reactions/"+urllib.parse.quote(emoji,safe="")+"/@me")
    else: raise ValueError("Check message length or reaction.")
    return []


def mount(root):
    root.configure(bg="#11191e")
    style=ttk.Style()
    style.theme_use("clam")
    style.configure("TButton",background="#263a40",foreground="#edf6ee",padding=6)
    style.map("TButton",background=[("active","#38554d")])
    def label(text):
        tk.Label(root,text=text,bg="#11191e",fg="#c1ea92",anchor="w").pack(fill="x",padx=14,pady=4)
    def row():
        f=tk.Frame(root,bg="#11191e"); f.pack(fill="x",padx=12,pady=4); return f
    def field(f,title,hidden=False):
        tk.Label(f,text=title,bg="#11191e",fg="white").pack(side="left")
        e=ttk.Entry(f,show="*" if hidden else "")
        e.pack(side="left",fill="x",expand=True,padx=5)
        return e
    def button(f,title,fn):
        ttk.Button(f,text=title,command=fn).pack(side="left",padx=3)
    label("MRF    /    DISCORD DESK     •     Paste a channel URL or IDs. Opening Discord needs no token.")
    a=row(); guild=field(a,"Server ID"); channel=field(a,"Channel ID")
    def put(e,v): e.delete(0,"end"); e.insert(0,v)
    def paste():
        try: link=root.clipboard_get().strip()
        except tk.TclError: return status.set("Copy a channel or event link first.")
        m=re.fullmatch(r"https://discord\.com/(channels|events)/([0-9]{15,21})/([0-9]{15,21})(?:/([0-9]{15,21}))?",link)
        if not m: return status.set("Expected a Discord channel, message or event URL.")
        put(guild,m[2]); put(channel,m[3] if m[1]=="channels" else ""); put(target,m[4] or "")
        if m[1]=="events": webbrowser.open(link)
    def launch():
        try: webbrowser.open("https://discord.com/channels/"+snow(guild.get())+"/"+snow(channel.get()))
        except ValueError as e: status.set(str(e))
    b=row(); button(b,"Paste link",paste); button(b,"Open channel / voice",launch)
    label("Optional bot access    •    Use only your approved bot on a trusted computer. Never enter a user token.")
    token=field(row(),"Bot token",True)
    c=row(); target=field(c,"Member or message ID")
    emoji=ttk.Combobox(c,values=["👍","✅","❤️","🎉"],width=6,state="readonly"); emoji.current(0); emoji.pack(side="right")
    d=row()
    status=tk.StringVar(value="Double-click a result to select a channel or message, or open an event.")
    tk.Label(root,textvariable=status,bg="#11191e",fg="#f5bd78",wraplength=650).pack(pady=3)
    box=tk.Listbox(root,bg="#17252b",fg="white",selectbackground="#3b654c",height=8)
    box.pack(fill="both",expand=True,padx=14)
    scroll=ttk.Scrollbar(root,orient="horizontal",command=box.xview)
    scroll.pack(fill="x",padx=14)
    box.configure(xscrollcommand=scroll.set)
    label("Send as bot    •    Mention notifications disabled")
    draft=tk.Text(root,height=3); draft.pack(fill="x",padx=14)
    def prepare(text):
        if draft.get("1.0","end-1c").strip() and not messagebox.askyesno("Replace draft","Replace your current Discord draft with the selected run totals?"):
            return False
        draft.delete("1.0","end")
        draft.insert("1.0",text)
        status.set("Local draft only. Check server, channel and totals before choosing Review and send.")
        return True
    root.prepare_summary=prepare
    pool=ThreadPoolExecutor(max_workers=1)
    state={"busy":False,"items":[]}
    def pick(_):
        if not box.curselection(): return
        ident=snow(state["items"][box.curselection()[0]][0])
        if state["op"]=="Events": webbrowser.open("https://discord.com/events/"+state["guild"]+"/"+ident)
        elif state["op"] in ("Channels","Voice"): put(guild,state["guild"]);put(channel,ident);put(target,"")
        elif state["op"]=="Read": put(guild,state["guild"]);put(channel,state["channel"]);put(target,ident)
    box.bind("<Double-Button-1>",pick)
    def run(op):
        if state["busy"]: return
        g,ch,value=guild.get(),channel.get(),target.get()
        text=draft.get("1.0","end-1c")
        symbol=emoji.get()
        if op in ("React","Send"):
            body=text if op=="Send" else symbol+" on message "+value
            if not messagebox.askyesno("Confirm "+op,f"Bot in server {g}\nChannel {ch}\n\n{body}\n\nContinue?"): return
        state["busy"]=True; status.set("Contacting Discord…")
        task=pool.submit(action,token.get(),g,ch,op,value,text,symbol)
        def finish():
            if not task.done(): root.after(100,finish);return
            state["busy"]=False
            try:
                items=task.result()
                box.delete(0,"end")
                state.update(items=items,op=op,guild=g,channel=ch)
                for ident,title in items: box.insert("end",title.replace("\n"," ")+"   •   "+ident)
                if op=="Send" and text==draft.get("1.0","end-1c"): draft.delete("1.0","end")
                status.set("Confirmed by Discord." if op in ("Send","React") else f"{len(items)} results for server {g}. Double-click to select.")
            except urllib.error.HTTPError as e: status.set(f"Discord HTTP {e.code}. Check bot permissions and IDs. Wait if rate limited.")
            except ValueError as e: status.set(str(e) if type(e) is ValueError else "Invalid response.")
            except Exception: status.set("Request failed. Check Discord before repeating any action.")
        finish()
    for op in ("Channels","Events","Member","Voice","Read","React"): button(d,op,lambda op=op:run(op))
    button(row(),"Review and send",lambda:run("Send"))
    return lambda:pool.shutdown(wait=False,cancel_futures=True)


def main():
    root=tk.Tk()
    root.title("MRF   /   Discord Desk")
    root.geometry("760x590")
    root.minsize(730,540)
    close=mount(root)
    root.mainloop()
    close()


if __name__=="__main__": main()
