"""One desktop shell for the three optional MRF tools."""
from pathlib import Path
import importlib.util, json, queue, threading, tkinter as tk, webbrowser
from tkinter import ttk, messagebox
from urllib.parse import urlencode, urlsplit
import discord_desk, updates, panels, library

HERE=Path(__file__).resolve().parent
BG="#0e161b"
PANEL="#17252b"
LIME="#bce888"
WHITE="#edf5f2"
GOLD="#f5bc76"


def player_url(link):
    base="http://127.0.0.1:18746/"
    if not link: return base
    u=urlsplit(link)
    if u.scheme!="https" or u.netloc.lower() not in ("youtube.com","www.youtube.com","music.youtube.com","m.youtube.com","youtu.be","www.youtu.be"):
        raise ValueError("Paste an HTTPS YouTube link or leave the field empty.")
    return base+"#"+urlencode({"link":link})


def load_player():
    path=HERE.parent/"MRF-Music"/"server.py"
    spec=importlib.util.spec_from_file_location("mrf_music",path)
    music=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(music)
    return music


class Companion:
    def __init__(self,root):
        self.root=root
        root.title("Mug Rootilities Forever   /   Companion")
        root.configure(bg=BG)
        root.geometry("970x750")
        root.minsize(820,680)
        self.server=None
        self.busy=False
        self.data={}
        self.messages=queue.Queue()
        bar=tk.Frame(root,bg=BG)
        bar.pack(fill="x",padx=22,pady=14)
        self.brand=panels.logo(root)
        root.iconphoto(True,self.brand)
        self.emblem=self.brand.subsample(5)
        tk.Label(bar,image=self.emblem,bg=BG).pack(side="left",padx=(0,12))
        tk.Label(bar,text="MRF   /   Companion",fg=LIME,bg=BG,font=("Segoe UI",18,"bold")).pack(side="left")
        tk.Label(bar,text="FOREVER     •     0.24.0",fg=GOLD,bg=BG,font=("Segoe UI",10,"bold")).pack(side="right")
        self.tabs=ttk.Notebook(root)
        self.tabs.pack(fill="both",expand=True,padx=18,pady=(0,16))
        def tab(name):
            f=tk.Frame(self.tabs,bg=PANEL)
            self.tabs.add(f,text=name)
            return f
        watch=tab("Update Watch")
        discord=tab("Discord Desk")
        music=tab("Music")
        self.discord=discord
        self.close_desk=discord_desk.mount(discord)
        style=ttk.Style()
        style.configure("TNotebook",background=BG,borderwidth=0)
        style.configure("TNotebook.Tab",background="#25343a",foreground=WHITE,padding=(10,8))
        style.map("TNotebook.Tab",background=[("selected",LIME)],foreground=[("selected",BG)])
        style.configure("Treeview",background=BG,fieldbackground=BG,foreground=WHITE,rowheight=26)
        style.configure("Treeview.Heading",background="#273d42",foreground=WHITE)
        self.build_watch(watch)
        self.build_music(music)
        self.extras=panels.Extras(self)
        self.redraw()
        root.protocol("WM_DELETE_WINDOW",self.close)

    def build_watch(self,f):
        self.summary=tk.StringVar(value="Run your first scan to create a local baseline.")
        tk.Label(f,textvariable=self.summary,bg=PANEL,fg=LIME,font=("Segoe UI",12,"bold")).pack(anchor="w",padx=16,pady=13)
        line=tk.Frame(f,bg=PANEL)
        line.pack(fill="x",padx=14)
        self.search=tk.StringVar()
        self.filter=tk.StringVar(value="All")
        tk.Label(line,text="Find",fg=WHITE,bg=PANEL).pack(side="left")
        ttk.Entry(line,textvariable=self.search,width=22).pack(side="left",padx=7)
        ttk.Combobox(line,textvariable=self.filter,state="readonly",values=("All","Review","Dependencies","Borrowed","Providers"),width=15).pack(side="left")
        for title,fn in (("Report",self.open_report),("Online scan",lambda:self.scan(True)),("Local scan",lambda:self.scan(False)),("Accept baseline",self.accept_baseline)):
            ttk.Button(line,text=title,command=fn).pack(side="right",padx=3)
        batch=tk.Frame(f,bg=PANEL)
        batch.pack(fill="x",padx=14,pady=(5,0))
        self.review_scope=tk.StringVar(value="All")
        ttk.Combobox(batch,textvariable=self.review_scope,state="readonly",
                     values=("All","Pending","Needs attention"),width=16).pack(side="left")
        ttk.Button(batch,text="Copy in-game checks",command=self.copy_game_review).pack(side="left",padx=6)
        ttk.Button(batch,text="Paste in-game results",command=self.paste_game_results).pack(side="left",padx=6)
        self.provider_summary=tk.StringVar()
        tk.Label(batch,textvariable=self.provider_summary,bg=PANEL,fg=LIME).pack(side="left",padx=6)
        self.status=tk.StringVar(value="Online scan uses GitHub and optional CurseForge. No addon files are changed.")
        tk.Label(f,textvariable=self.status,fg=GOLD,bg=PANEL).pack(anchor="w",padx=16,pady=10)
        pane=tk.Frame(f,bg=BG)
        pane.pack(fill="both",expand=True,padx=14)
        cols=("Addon","Installed","Reference","Comparison","Local files")
        self.table=ttk.Treeview(pane,columns=cols,show="headings",selectmode="browse")
        for col,w in zip(cols,[210,108,108,150,170]):
            self.table.heading(col,text=col)
            self.table.column(col,width=w,anchor="w",minwidth=60)
        scroll=ttk.Scrollbar(pane,command=self.table.yview)
        scroll.pack(side="right",fill="y")
        self.table.configure(yscrollcommand=scroll.set)
        self.table.pack(fill="both",expand=True)
        self.table.tag_configure("review",foreground=GOLD)
        self.detail=tk.StringVar(value="Select an addon to review its source and dependency details.")
        tk.Label(f,textvariable=self.detail,bg=PANEL,fg=WHITE,anchor="w",justify="left",wraplength=750,height=4).pack(fill="x",padx=16,pady=6)
        self.table.bind("<<TreeviewSelect>>",self.describe)
        for var in (self.search,self.filter): var.trace_add("write",self.redraw)
        state=HERE/"inventory.json"
        if state.exists():
            try:
                saved=json.loads(state.read_text("utf8"))
                if Path(saved["root"])==updates.DEFAULT:
                    self.data=saved["addons"]
                    self.redraw()
            except (OSError,KeyError,ValueError):
                self.status.set("Previous inventory unreadable. Check inventory.json.")

    def redraw(self,*args):
        self.table.delete(*self.table.get_children())
        self.detail.set("Select an addon for source and dependency details. Report includes removed folders.")
        review=0
        for name,d in sorted(self.data.items(),key=lambda kv:kv[0].lower()):
            flag=bool(d.get("missing") or d.get("drift") or d.get("status")=="Newer listed" or
                      d.get("source")=="Lookup failed" or d.get("change","").startswith(("Added","Changed")) or "Feed was" in d.get("change","") or
                      (name in updates.PINS and d.get("version")!=updates.PINS[name][0]))
            review+=int(flag)
            group=self.filter.get()
            if self.search.get().casefold() not in name.casefold(): continue
            if group=="Borrowed" and name not in updates.PINS: continue
            if group=="Review" and not flag: continue
            if group=="Providers" and not d.get("providerCheck"): continue
            if group=="Dependencies" and not (d.get("missing") or d.get("client")): continue
            self.table.insert("","end",values=(name,d.get("version") or "?",d.get("reference") or "—",d.get("status","Rescan"),d.get("change","—")),tags=("review" if flag else "ok",))
        self.summary.set(f"{len(self.data)} addons    /    {review} to review    /    {len(self.table.get_children())} shown")
        counts=self.provider_counts()
        self.provider_summary.set(f"{counts['V']} verified  •  {counts['A']} need attention  •  {counts['P']} pending")

    def describe(self,_):
        selection=self.table.selection()
        if not selection:return
        name=self.table.item(selection[0],"values")[0]
        d=self.data[name]
        lines=[d.get("source","No feed")]
        if name in updates.PINS: lines.append("Embedded "+updates.PINS[name][0])
        for key,text in (("drift","Input differences"),("missing","Required missing"),("client","Check in client"),("absent_optional","Optional absent"),("requires","Required")):
            if d.get(key):lines.append(text+" • "+", ".join(d[key]))
        if d.get("providerCheck"): lines.append(d["providerCheck"])
        result=self.saved_results().get(name)
        if result:
            family=updates.game_provider_families(self.data).get(name)
            if updates.result_matches(name,result,family):
                lines.append("In-game result • "+updates.REVIEW_LABELS[result["code"]])
            else:
                lines.append("Previous in-game result is for different files")
        self.detail.set("    /    ".join(lines))

    def copy_game_review(self):
        batch=updates.game_review_batch(self.data,self.saved_results(),self.review_scope.get())
        if not batch:
            self.status.set("No changed providers match this scope. Check the filter and latest scan.")
            return
        self.root.clipboard_clear()
        self.root.clipboard_append(batch)
        self.status.set("Copied provider checks. Paste and import in /mrf provider review.")

    def saved_results(self):
        extras=getattr(self,"extras",None)
        return extras.state.get("providerResults",{}) if extras else {}

    def provider_counts(self):
        counts=dict.fromkeys(updates.REVIEW_LABELS,0)
        saved=self.saved_results()
        for name,family in updates.game_provider_families(self.data).items():
            if any(d.get("providerCheck") for d in family.values()):
                result=saved.get(name)
                code=result["code"] if result and updates.result_matches(name,result,family) else "P"
                counts[code]+=1
        return counts

    def paste_game_results(self):
        if self.busy:return
        try:
            matched,stale=updates.parse_game_results(self.root.clipboard_get(),self.data)
        except tk.TclError:
            self.status.set("Copy the exported result from WoW first.")
            return
        except ValueError as error:
            self.status.set(str(error))
            return
        if not matched:
            self.status.set(f"No matches in the latest scan ({stale} stale). Scan and copy fresh checks.")
            return
        state=self.extras.state
        previous=self.saved_results()
        state["providerResults"]={**previous,**matched}
        try:
            library.store(self.extras.path,state)
        except OSError:
            state["providerResults"]=previous
            self.status.set("Could not save provider results. Check the Companion folder.")
            return
        self.redraw()
        self.status.set(f"Imported {len(matched)} in-game results. {stale} skipped because the scan differs.")

    def accept_baseline(self):
        if self.busy or not self.data:return
        counts=self.provider_counts()
        detail=f"Provider results for the last scan\n{counts['V']} verified, {counts['A']} need attention, {counts['P']} pending"
        if not messagebox.askyesno("Accept baseline",detail+"\n\nUse this scan as the new local review baseline?"):
            return
        try:
            self.data=updates.accept_baseline()
        except (OSError,ValueError,KeyError):
            self.status.set("Run a local scan for this installation first.")
            return
        self.redraw()
        self.extras.refresh()
        self.status.set("Baseline accepted. Run a fresh scan to regenerate the HTML report.")

    def open_report(self):
        file=HERE/"Update Watch.html"
        if file.is_file(): webbrowser.open(file.as_uri())
        else: self.status.set("Run a scan first.")

    def scan(self,online):
        if self.busy:return
        self.busy=True
        self.status.set("Checking installed files…")
        def worker():
            try:
                result,_=updates.refresh(online=online,progress=lambda name:self.messages.put(("progress",name)))
                self.messages.put(("done",result))
            except Exception as exc:
                self.messages.put(("error",type(exc).__name__))
        threading.Thread(target=worker,daemon=True).start()
        self.root.after(150,self.poll)

    def poll(self):
        while not self.messages.empty():
            kind,value=self.messages.get()
            if kind=="progress": self.status.set("Checking files and release sources    /    "+value)
            else:
                self.busy=False
                if kind=="done":
                    self.data=value
                    self.redraw()
                    self.extras.refresh()
                    self.status.set("Scan complete. Review flagged rows and check compatibility before installing.")
                else:self.status.set("Scan failed • "+value+" • Check the installation path and report folder.")
        if self.busy:self.root.after(150,self.poll)

    def build_music(self,f):
        tk.Label(f,text="Music library",font=("Segoe UI",18,"bold"),bg=PANEL,fg=LIME).pack(anchor="w",padx=28,pady=(35,8))
        tk.Label(f,text="Paste a video or playlist from /mrf music, or leave this blank to open your library.",bg=PANEL,fg=WHITE).pack(anchor="w",padx=28)
        self.link=ttk.Entry(f)
        self.link.pack(fill="x",padx=28,pady=18)
        ttk.Button(f,text="Open browser player",command=self.play).pack(anchor="w",padx=28)
        self.music_status=tk.StringVar(value="Playback stays in your browser. Press M on the player page for compact mode.")
        tk.Label(f,textvariable=self.music_status,bg=PANEL,fg=GOLD).pack(anchor="w",padx=28,pady=16)

    def play(self):
        try:
            url=player_url(self.link.get().strip())
            if not self.server:
                music=load_player()
                self.server=music.ThreadingHTTPServer(music.HOST,music.Player)
                threading.Thread(target=self.server.serve_forever,daemon=True).start()
            webbrowser.open(url)
            self.music_status.set("Choose Load & save for a pasted link. Close the browser tab to stop playback.")
        except ValueError:self.music_status.set("Use an HTTPS YouTube link.")
        except FileNotFoundError:self.music_status.set("Keep MRF-Music next to MRF-Tools.")
        except OSError:self.music_status.set("Local player unavailable. Close any existing standalone MRF Music server first.")

    def close(self):
        self.close_desk()
        if self.server:
            self.server.shutdown()
            self.server.server_close()
        self.root.destroy()


if __name__=="__main__":
    window=tk.Tk()
    Companion(window)
    window.mainloop()
