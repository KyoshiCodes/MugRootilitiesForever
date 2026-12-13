"""Companion pages. Everything stays on this computer."""
import json, subprocess
import tkinter as tk
from tkinter import ttk, messagebox
from pathlib import Path
import updates
import library, charts

HERE=Path(__file__).resolve().parent
PANEL="#17252b"
WHITE="#edf5f2"
LIME="#bce888"
GOLD="#f5bc76"


def logo(root):
    # The existing in-game texture is a top-left, uncompressed 24-bit TGA.
    raw=(HERE/"MRF.tga").read_bytes()
    if raw[:3]!=bytes((0,0,2)) or raw[12:18]!=bytes((0,1,0,1,24,32)):
        raise ValueError("Unexpected logo format")
    pixels=raw[18:18+256*256*3]
    rgb=bytearray(pixels)
    rgb[::3],rgb[2::3]=pixels[2::3],pixels[::3]
    return tk.PhotoImage(master=root,data=b"P6\n256 256\n255\n"+bytes(rgb),format="PPM")


def line(frame,text,color=WHITE):
    label=tk.Label(frame,text=text,fg=color,bg=PANEL,justify="left",anchor="w",wraplength=750)
    label.pack(fill="x",padx=15,pady=6)
    return label


def bar(frame):
    f=tk.Frame(frame,bg=PANEL)
    f.pack(fill="x",padx=12,pady=5)
    return f


def button(row,text,fn):
    ttk.Button(row,text=text,command=fn).pack(side="left",padx=4)


def table(frame,columns):
    pane=bar(frame)
    pane.pack_configure(expand=True,fill="both")
    tree=ttk.Treeview(pane,columns=list(columns),show="headings",selectmode="browse",height=6)
    for k,w in columns.items():
        tree.heading(k,text=k)
        tree.column(k,width=w,minwidth=40)
    scroll=ttk.Scrollbar(pane,command=tree.yview)
    scroll.pack(side="right",fill="y")
    tree.configure(yscrollcommand=scroll.set)
    tree.pack(fill="both",expand=True)
    return tree


class Extras:
    def __init__(self,app):
        self.app=app
        self.path=HERE/"companion-local.json"
        self.state=json.loads(self.path.read_text("utf8")) if self.path.exists() else {}
        self.sessions=self.state.setdefault("characters",{})
        def tab(title):
            f=tk.Frame(app.tabs,bg=PANEL)
            app.tabs.add(f,text=title)
            return f
        self.notes=tab("Inbox")
        self.characters(tab("Sessions"))
        self.compare=charts.Compare(tab("Compare"),self)
        self.inbox()
        self.retirement(tab("Consolidate"))

    def characters(self,f):
        line(f,"CHARACTER SESSIONS     /     Paste all parts from /mrf runs → Export → Copy all run totals.",LIME)
        row=bar(f)
        self.character=ttk.Combobox(row,width=25,values=sorted(self.sessions))
        self.character.pack(side="left",padx=4)
        self.character.bind("<<ComboboxSelected>>",lambda _:self.display())
        if self.sessions:self.character.set(sorted(self.sessions)[0])
        button(row,"Import snapshot",self.import_runs)
        button(row,"Clear input",lambda:self.input.delete("1.0","end"))
        button(row,"Forget character",self.forget)
        self.input=tk.Text(f,height=4,bg="#0e161b",fg=WHITE,insertbackground=WHITE,wrap="none")
        self.input.pack(fill="x",padx=15,pady=3)
        controls=bar(f)
        button(controls,"Draft Discord summary",self.draft)
        button(controls,"Select all runs",lambda:self.runs.selection_set(*self.runs.get_children()))
        tk.Label(controls,text="Selected timed runs only. Review the draft in Discord Desk.",bg=PANEL,fg=WHITE).pack(side="left",padx=5)
        self.summary=line(f,"",GOLD)
        self.trend=line(f,"",LIME)
        self.runs=table(f,{"Run":216,"Farm":151,"Min":62,"XP":80,"Net g":78,"Items":65,"Kills":65,"Rep":65})
        self.runs.configure(selectmode="extended")
        self.rate=line(f,"",WHITE)
        self.runs.bind("<<TreeviewSelect>>",lambda _:self.selected_run())
        self.display()

    def draft(self):
        rows=[self.current[int(i)] for i in self.runs.selection()]
        text=library.run_draft(rows)
        if not text:
            messagebox.showinfo("Sessions","Select one or more timed runs first.")
        elif self.app.discord.prepare_summary(text):
            self.app.tabs.select(self.app.discord)

    def import_runs(self):
        name=self.character.get().strip()
        if not 1<=len(name)<=64:
            messagebox.showerror("Character","Enter a character and realm label first.")
            return
        try: rows=library.parse_runs(self.input.get("1.0","end-1c"))
        except ValueError as exc:
            messagebox.showerror("Import",str(exc));return
        if not messagebox.askyesno("Import snapshot",f"Save {len(rows)} runs for {name} locally? This replaces any earlier snapshot for this label."):
            return
        self.compare.record(name,rows)
        self.sessions[name]=rows
        self.compare.refresh()
        library.store(self.path,self.state)
        self.character.configure(values=sorted(self.sessions))
        self.character.set(name)
        self.input.delete("1.0","end")
        self.display()

    def forget(self):
        name=self.character.get()
        if name in self.sessions and messagebox.askyesno("Forget character",f"Remove local snapshots and comparison profiles for {name}? Game data stays unchanged."):
            del self.sessions[name]
            self.compare.remove(name)
            library.store(self.path,self.state)
            self.character.configure(values=sorted(self.sessions))
            self.character.set("")
            self.display()

    def display(self):
        self.runs.delete(*self.runs.get_children())
        self.current=self.sessions.get(self.character.get(),[])
        self.trend.config(text=library.session_trend(self.current) if self.current else "")
        if not self.current:
            self.summary.config(text="Choose a saved character or enter a new label above. Only the pasted totals are imported.")
            self.rate.config(text="Snapshots stay on this computer.")
            return
        total,rates=library.totals(self.current)
        self.summary.config(text=f"{self.character.get()}    •    {len(self.current)} runs    •    {total['seconds']/3600:.2f} h    •    {total['xp']:,} XP    •    {total['net']/10000:+.2f} g    •    {total['items']:,} items    •    {total['kills']:,} group kills")
        for i,r in enumerate(self.current):
            self.runs.insert("","end",iid=str(i),values=(r["title"],r["farm"],round(r["seconds"]/60,1),r["xp"],f"{r['net']/10000:+.2f}",r["items"],r["kills"],r["rep"]))
        self.show_rates("All runs",rates)

    def selected_run(self):
        selected=self.runs.selection()
        if selected:
            rows=[self.current[int(i)] for i in selected]
            _,rates=library.totals([r for r in rows if r["seconds"]>0])
            self.show_rates(f"{len(rows)} selected",rates)
        elif self.current:
            self.show_rates("All runs",library.totals(self.current)[1])

    def show_rates(self,title,r):
        self.rate.config(text=title+"    /    "+(f"{r['xp']:,.0f} XP/h    •    {r['net']/10000:+.2f} net g/h    •    {r['items']:.1f} items/h    •    {r['rep']:.1f} rep/h" if r["xp"] is not None else "No active time"))

    def inbox(self):
        line(self.notes,"UPDATE INBOX     /     Findings from your last scan. Acknowledge a row to hide it until its details change.",LIME)
        self.seen=False
        self.category=ttk.Combobox(bar(self.notes),state="readonly",values=["All","Dependencies","Borrowed","Providers","Releases","Inventory"])
        self.category.current(0)
        self.category.pack(side="left",padx=4)
        self.category.bind("<<ComboboxSelected>>",lambda _:self.refresh(self.seen))
        self.alerts=table(self.notes,{"Addon":220,"Review":560})
        row=bar(self.notes)
        button(row,"Review addon",self.review)
        button(row,"Acknowledge",self.ack)
        button(row,"Show acknowledged",lambda:self.refresh(True))
        button(row,"Unread",self.refresh)
        button(row,"Restore selected",self.restore)
        self.description=line(self.notes,"",GOLD)
        self.alerts.bind("<<TreeviewSelect>>",lambda _:self.describe())
        self.refresh()

    def describe(self):
        if self.alerts.selection():
            self.description.config(text=self.alerts.item(self.alerts.selection()[0],"values")[1])

    def review(self):
        if self.alerts.selection():
            name=self.alerts.item(self.alerts.selection()[0],"values")[0]
            self.app.filter.set("All")
            self.app.search.set(name)
            self.app.tabs.select(0)

    def ack(self):
        keys=self.alerts.selection()
        if not keys:return
        self.state["ack"]=sorted(set(self.state.get("ack",[]))|set(keys))
        library.store(self.path,self.state)
        self.refresh()

    def restore(self):
        if not self.seen or not self.alerts.selection():return
        self.state["ack"]=sorted(set(self.state.get("ack",[]))-set(self.alerts.selection()))
        library.store(self.path,self.state)
        self.refresh(True)

    def refresh(self,seen=False):
        self.seen=seen
        entries=library.notifications(self.app.data)
        self.alerts.delete(*self.alerts.get_children())
        ack=set(self.state.get("ack",[]))
        unread=sum(k not in ack for k,_,_ in entries)
        for key,name,note in entries:
            if self.category.get() not in ("All",library.category(note)):continue
            if (key in ack)==seen:self.alerts.insert("","end",iid=key,values=(name,note))
        self.app.tabs.tab(self.notes,text=f"Inbox ({unread})")
        self.description.config(text="Acknowledged findings" if seen else f"{unread} unread findings. Run Update Watch for a fresh check.")

    def retirement(self,f):
        line(f,"CONSOLIDATION     /     Standalone copies only",LIME)
        line(f,"Moving a folder affects every character in this installation. Test the MRF replacement on every affected character first. Closing WoW is required. Nothing is deleted.")
        for name,description in library.OPTIONS.items():
            line(f,name+"    →    MRF",GOLD)
            line(f,description)
            row=bar(f)
            button(row,"Park standalone",lambda n=name:self.move(n,False))
            button(row,"Restore standalone",lambda n=name:self.move(n,True))
        line(f,"Keep Auctionator for market data, QuestieDB for drop sources and HeadHunter for shared bounties. Review other overlaps with /mrf audit.")
        self.outcome=line(f,"Parked folders remain in Interface / MRF-Retired. Recheck Update Watch after changes.",GOLD)

    def move(self,name,restore):
        if self.app.busy:
            self.outcome.config(text="Wait for the running scan to finish.");return
        prompt="Restore the original folder? Check for conflicting modules before login." if restore else "Have you verified the replacement on every character? Move this folder out of AddOns?"
        if not messagebox.askyesno(name,prompt,default="no"):return
        try: target=library.park(name,restore)
        except (OSError,ValueError,subprocess.TimeoutExpired) as exc:
            self.outcome.config(text=str(exc));return
        self.outcome.config(text=f"Moved to {target}. Run a local scan to refresh the inventory.")
