"""Compare pasted character runs and bounded local snapshot history."""
import tkinter as tk
from tkinter import ttk, messagebox
from datetime import datetime, timezone
import library

METRICS={"XP/h":"xp","Net gold/h":"net","Items/h":"items","Group kills/h":"kills","Rep/h":"rep"}
COLORS=("#bce888","#73d7fc")
BG="#17252b"


def rates(rows):
    timed=[row for row in rows if row["seconds"]>0]
    values=library.totals(timed)[1]
    if values["net"] is not None:
        values["net"]/=10000
    return values


def snapshot(history,rows):
    sums=library.totals(rows)[0]
    values=rates(rows)
    if history and history[-1]["totals"]==sums and history[-1]["rates"]==values:
        return
    history.append(dict(at=datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC"),
                        totals=sums,rates=values,count=len(rows)))
    del history[:-24]


class Compare:
    def __init__(self,frame,owner):
        self.owner=owner
        self.history=owner.state.setdefault("history",{})
        self.profiles=owner.state.setdefault("profiles",{})
        for name,rows in owner.sessions.items():
            if name not in self.history:
                self.record(name,rows)
        def row():
            r=tk.Frame(frame,bg=BG)
            r.pack(fill="x",padx=14,pady=7)
            return r
        def combo(parent,width,values=(),editable=False):
            box=ttk.Combobox(parent,width=width,values=values,state="normal" if editable else "readonly")
            box.pack(side="left",padx=4)
            if values:box.current(0)
            if not editable:box.bind("<<ComboboxSelected>>",self.draw)
            return box
        top=row()
        self.profile=combo(top,25,editable=True)
        for label,fn in [("Save profile",self.save),("Load",self.load),("Delete",self.delete)]:
            ttk.Button(top,text=label,command=fn).pack(side="left",padx=4)
        controls=row()
        self.a=combo(controls,20)
        self.b=combo(controls,20)
        self.metric=combo(controls,14,list(METRICS))
        self.view=combo(controls,13,["Runs","Snapshots"])
        self.fields=[self.a,self.b,self.metric,self.view]
        self.legend=[]
        for color in COLORS:
            label=tk.Label(frame,bg=BG,fg=color,font=("Segoe UI",10,"bold"),anchor="w")
            label.pack(fill="x",padx=18)
            self.legend.append(label)
        self.delta=tk.Label(frame,bg=BG,fg="#f5bc76",anchor="w")
        self.delta.pack(fill="x",padx=18,pady=5)
        self.chart=tk.Canvas(frame,bg="#0e161b",highlightthickness=0,height=200)
        self.chart.pack(fill="both",expand=True,padx=16)
        self.tip=tk.Label(frame,bg=BG,fg="#edf5f2",anchor="w",wraplength=740)
        self.tip.pack(fill="x",padx=18,pady=9)
        self.chart.bind("<Configure>",self.draw)
        self.chart.bind("<Motion>",self.hover)
        self.chart.bind("<Leave>",lambda _:self.tip.config(text=self.hint))
        self.refresh()

    def record(self,name,rows):
        snapshot(self.history.setdefault(name,[]),rows)

    def remove(self,name):
        self.history.pop(name,None)
        for key,fields in list(self.profiles.items()):
            if name in fields[:2]:
                del self.profiles[key]
                if key==self.profile.get():self.profile.set("")
        self.refresh()

    def refresh(self):
        names=sorted(self.owner.sessions)
        for i,box in enumerate([self.a,self.b]):
            box.configure(values=names)
            if box.get() not in names:
                box.set(next((n for n in names if not i or n!=self.a.get()),""))
        self.profile.configure(values=sorted(self.profiles))
        self.draw()

    def persist(self):
        library.store(self.owner.path,self.owner.state)
        self.profile.configure(values=sorted(self.profiles))

    def save(self):
        key=self.profile.get().strip()
        if not self.a.get() or not 1<=len(key)<=48:
            return messagebox.showinfo("Compare","Import a character and enter a profile name of up to 48 characters.")
        if key in self.profiles and not messagebox.askyesno("Compare",f"Replace {key}?"):return
        self.profiles[key]=[box.get() for box in self.fields]
        self.profile.set(key)
        self.persist()

    def load(self):
        for box,value in zip(self.fields,self.profiles.get(self.profile.get(),[])):
            box.set(value)
        self.draw()

    def delete(self):
        key=self.profile.get()
        if key in self.profiles and messagebox.askyesno("Compare",f"Delete profile {key}?"):
            del self.profiles[key]
            self.profile.set("")
            self.persist()

    def hover(self,event):
        hits=[msg for x,y,msg in self.points if abs(event.x-x)<7 and abs(event.y-y)<7]
        self.tip.config(text="    /    ".join(hits[:2]) or self.hint)

    def draw(self,event=None):
        c=self.chart
        c.delete("all")
        self.points=[]
        metric=METRICS[self.metric.get()]
        history=self.view.get()=="Snapshots"
        self.hint="Oldest to newest by position. Hover a point for details. Untimed runs leave gaps."
        series=[]
        averages=[]
        for i,name in enumerate([self.a.get(),self.b.get()]):
            rows=self.owner.sessions.get(name,[])
            avg=rates(rows)[metric]
            averages.append(avg)
            value="—" if avg is None else f"{avg:,.2f}"
            self.legend[i].config(text=f"{'AB'[i]}   {name[:40]}    •    {len(rows)} runs    •    {value} {self.metric.get()} weighted" if name else "Import a character under Sessions")
            if history:
                data=[(s["at"],s["rates"][metric]) for s in self.history.get(name,[])]
            else:
                data=[(r["title"],rates([r])[metric]) for r in reversed(rows)]
            series.append(data)
        a,b=averages
        delta=f"Current A − B    {a-b:+,.2f} {self.metric.get()}" if None not in averages else "Choose two characters with timed runs for a comparison."
        self.delta.config(text=delta)
        self.tip.config(text=self.hint)
        values=[v for data in series for _,v in data if v is not None]
        w,h=c.winfo_width(),c.winfo_height()
        if w<160 or h<70:return
        if not values:
            c.create_text(w/2,h/2,text="Paste /mrf runs totals in Sessions to start charting.",fill="#edf5f2")
            return
        low,high=min(0,min(values)),max(0,max(values))
        if low==high:high=1
        for j in range(5):
            y=16+j*(h-42)/4
            c.create_line(84,y,w-16,y,fill="#2c444c")
            c.create_text(78,y,anchor="e",text=f"{high-(high-low)*j/4:,.2f}",fill="#b6cbce")
        length=max(map(len,series))
        for i,data in enumerate(series):
            last=None
            for j,(label,value) in enumerate(data):
                if value is None:
                    last=None
                    continue
                x=w-18-(len(data)-1-j)*(w-110)/max(1,length-1)
                y=16+(high-value)*(h-42)/(high-low)
                if last:c.create_line(*last,x,y,fill=COLORS[i],width=2)
                c.create_oval(x-4,y-4,x+4,y+4,fill=COLORS[i],outline="")
                self.points.append((x,y,f"{'AB'[i]}   {label[:55]}   {value:,.2f} {self.metric.get()}"))
                last=x,y
        c.create_text(w-14,h-12,text="Latest",anchor="e",fill="#b6cbce")
