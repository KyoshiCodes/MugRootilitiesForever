"""Local session transfer, maintenance notes and opt-in standalone addon parking."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import updates

HEADER="Run\tFarm\tSavedEpoch\tSeconds\tXP\tNetCopper\tIncomeCopper\tItems\tGroupKills\tReputation"
OPTIONS={"HunterForever":"Hunter tools, bestiary and /hf. Verify MRF Hunter, pet care and ammo on all hunters.",
         "Fieldbook":"Goals, recipes and journal. Verify plans and saved history for each character."}


def parse_runs(text):
    lines=text.strip("\r\n\ufeff").splitlines()
    if not lines or lines[0]!=HEADER:
        raise ValueError("Use Run library → Export → Copy all run totals. Start with the header.")
    runs=[]
    for i,line in enumerate(lines[1:],2):
        if not line:continue
        parts=line.split("\t")
        if len(parts)!=10: raise ValueError(f"Incomplete run on line {i}. Paste each part on its own line.")
        try:
            epoch=int(parts[2] or "0")
            seconds=float(parts[3])
            xp,net,income,items,kills,rep=(int(v) for v in parts[4:])
            if not 0<=seconds<=1e10 or min(epoch,xp,income,items,kills)<0 or max(epoch,xp,income,items,kills,abs(net),abs(rep))>10**15:
                raise ValueError()
        except ValueError:
            raise ValueError(f"Check the numeric fields on line {i}.") from None
        runs.append(dict(title=parts[0],farm=parts[1],epoch=epoch,seconds=seconds,xp=xp,net=net,
                         income=income,items=items,kills=kills,rep=rep))
    if not 1<=len(runs)<=50: raise ValueError("Expected one to 50 saved runs.")
    return runs


def totals(runs):
    sums={k:sum(row[k] for row in runs) for k in ("seconds","xp","net","income","items","kills","rep")}
    factor=3600/sums["seconds"] if sums["seconds"] else None
    return sums,{k:v*factor if factor else None for k,v in sums.items() if k!="seconds"}


def store(path,data):
    temp=path.with_suffix(".tmp")
    temp.write_text(json.dumps(data,ensure_ascii=False),"utf8")
    temp.replace(path)


def session_trend(rows):
    timed=[r for r in rows if r["seconds"]>0]
    if len(timed)<6:return "Import six timed runs for a three-run trend."
    a,b=[totals(group)[1] for group in (timed[:3],timed[3:6])]
    return (f"Latest 3 vs previous 3    •    {a['xp']-b['xp']:+,.0f} XP/h    •    "
            f"{(a['net']-b['net'])/10000:+.2f} net g/h    •    {a['items']-b['items']:+.1f} items/h")


def run_draft(rows):
    timed=[r for r in rows if r["seconds"]>0]
    if not timed:return ""
    s,r=totals(timed)
    return (f"**MRF · {len(timed)} timed runs · {s['seconds']/60:.1f} min**\n"
            f"{s['xp']:,} XP ({r['xp']:,.0f}/h) · {s['net']/10000:+.2f} net gold ({r['net']/10000:+.2f}/h)\n"
            f"{s['items']:,} items · {s['kills']:,} group kills · {s['rep']:+,} reputation")


def category(note):
    if note.startswith("Provider check"):return "Providers"
    if note.startswith(("Missing required","Verify in client")):return "Dependencies"
    if note.startswith(("Embedded ","Review input changes")):return "Borrowed"
    if note.startswith(("New release","Release lookup","Feed was")):return "Releases"
    return "Inventory"


def notifications(data):
    rows=[]
    for name,d in sorted(data.items()):
        notes=[]
        if d.get("providerCheck"): notes.append("Provider check • "+d["providerCheck"])
        if d.get("missing"): notes.append("Missing required • "+", ".join(d["missing"]))
        if d.get("client"): notes.append("Verify in client • "+", ".join(d["client"]))
        if d.get("drift"): notes.append("Review input changes • "+", ".join(d["drift"]))
        if d.get("status")=="Newer listed": notes.append("New release • "+d["reference"])
        if d.get("source")=="Lookup failed": notes.append("Release lookup failed")
        if name in updates.PINS and d.get("version")!=updates.PINS[name][0]:
            notes.append("Embedded "+updates.PINS[name][0]+" • Installed "+(d.get("version") or "?"))
        if d.get("change","").startswith(("Added","Changed")) or "Feed was" in d.get("change",""):
            notes.append(d["change"])
        for note in notes:
            key=hashlib.sha256(json.dumps([name,note,d.get("hash")]).encode()).hexdigest()
            rows.append((key,name,note))
    return rows


def closed():
    if os.name!="nt":return False
    result=subprocess.run([str(Path(os.environ["SystemRoot"])/"System32"/"tasklist.exe"),"/FO","CSV","/NH"],capture_output=True,timeout=10,
                          creationflags=subprocess.CREATE_NO_WINDOW)
    rows=result.stdout.lower().splitlines()
    if result.returncode or not any(row.startswith(b'"') for row in rows):return False
    return not any(row.startswith(b'"wow') and not row.startswith(b'"wowup') for row in rows)


def park(name,restore=False):
    """Only the two original unmodified folder names. Always recheck before moving."""
    if name not in OPTIONS or not closed(): raise ValueError("Close WoW first. Only the two verified standalone names are supported.")
    root=updates.DEFAULT
    archive=root.parent/"MRF-Retired"
    if root.resolve()!=root or archive.resolve()!=archive: raise ValueError("Unexpected installation path.")
    source,target=(archive/name,root/name) if restore else (root/name,archive/name)
    if not source.is_dir() or source.resolve()!=source or os.path.lexists(target):
        raise ValueError("Source missing, redirected or destination already occupied. Nothing moved.")
    if any(p.is_symlink() or p.is_junction() for p in source.rglob("*")):
        raise ValueError("Standalone contains redirected paths. Review manually.")
    if not (source/(name+".toc")).is_file():raise ValueError("Expected original manifest missing.")
    if not restore:
        mrf=root/"MugRootilitiesForever"
        if not (mrf/"MugRootilitiesForever.toc").is_file() or not (mrf/"Modules"/name/"Core.lua").is_file():
            raise ValueError("Install the MRF replacement first.")
        for folder in root.iterdir():
            if folder==source or not folder.is_dir(): continue
            for toc in folder.glob("*.toc"):
                for line in toc.read_text("utf-8-sig",errors="replace").splitlines():
                    key,_,value=line.partition(":")
                    if key.strip().removeprefix("##").strip().lower() in ("dependencies","requireddeps","deps"):
                        if name.casefold() in value.replace(","," ").casefold().split():
                            raise ValueError("Required by "+folder.name+". Keep this addon installed.")
        archive.mkdir(exist_ok=True)
    if not closed() or os.path.lexists(target):raise ValueError("Client or destination changed.")
    source.rename(target)
    return target
