"""Read-only addon inventory. Reports and the last successful local scan live beside this script."""
import argparse, datetime, hashlib, html, json, os, re, urllib.request, webbrowser
from pathlib import Path

HERE = Path(__file__).resolve().parent
DEFAULT = Path(r"C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns")
PINS = {"HunterForever": ("1.8.15","1797102","Hunter tools, pets and ammo"),
        "OneForAll": ("6.14.0","1714201","Recipe, talent and transport data")}
GITHUB = {"BetterVendorPrice":"mooreatv/BetterVendorPrice","AuctionDB":"mooreatv/AuctionDB",
          "BigWigs_Forever":"BigWigsMods/BigWigs_Forever","ForeverCore":"cjber/forever-core",
          "Capping":"BigWigsMods/Capping","ShortestPathForever":"cjber/shortest-path-forever",
          "Immersion":"seblindfors/Immersion"}
SOURCES = {"HunterForever":"hunter-forever","OneForAll":"oneforall-forever","Auctionator":"auctionator"}


PROVIDERS = {
    "Auctionator": "Refresh its prices and check /mrf workshop and /mrf forecast.",
    "QuestieDB": "Check possible drops for a known enemy in /mrf drops.",
    "GearQuestForever": "Track a hunt and check /mrf wishlist.",
    "Mastercraft": "Check Mastercraft material counts in /mrf goals.",
    "OpenXP": "Select a guide and check the current step in /mrf travel.",
    "ShortestPathForever": "Set directions from a saved /mrf world location.",
    "ElvUI": "Check both MRF themes and the HUD editor next to your action bars.",
    "ElvUI_MerathilisUI": "Check the Merathilis appearance and saved HUD positions.",
    "BetterVendorPrice": "Check one vendor tooltip for duplicate price lines.",
    "TomTom": "Check waypoint fallback from a saved journal position.",
    "HawkTimer": "Check the Hunter Hawk timer handoff in /mrf hunter.",
    "LFGForever": "Check the group finder shortcut in Class Companion.",
    "Fieldbook": "Review goal, recipe and journal ownership in /mrf audit.",
}


def provider_check(name):
    if name in PROVIDERS:
        return PROVIDERS[name]
    for family in ("OpenXP", "GearQuestForever"):
        if name.startswith(family+"_"):
            return PROVIDERS[family]
    return ""


GAME_REVIEW = ("Auctionator","GearQuestForever","QuestieDB","OpenXP","ShortestPathForever",
               "Mastercraft","ElvUI_MerathilisUI")


def game_provider_families(addons):
    families={}
    for name in GAME_REVIEW:
        if name not in addons:
            continue
        family={name:addons[name]}
        if name in ("OpenXP","GearQuestForever"):
            family.update((key,d) for key,d in addons.items() if key.startswith(name+"_"))
        families[name]=family
    return families


def family_fingerprint(family):
    signature=hashlib.sha256()
    for key,d in sorted(family.items()):
        signature.update((key+":"+d["hash"]+"\n").encode())
    return signature.hexdigest()[:16]


def game_review_batch(addons,results=None,scope="All"):
    rows=[]
    for name,family in game_provider_families(addons).items():
        version=family[name].get("version","")
        if not re.fullmatch(r"[a-zA-Z0-9_.-]{1,48}",version) or not any(d.get("providerCheck") for d in family.values()):
            continue
        recorded=(results or {}).get(name)
        code=recorded["code"] if recorded and result_matches(name,recorded,family) else "P"
        if scope=="All" or REVIEW_LABELS[code]==scope:
            rows.append(f"{name}:{version}:{family_fingerprint(family)}")
    prefix="MRF22;" if scope=="All" else "MRF24;"
    message=prefix+";".join(rows)
    return message if rows and len(message)<=768 else ""


REVIEW_LABELS={"V":"Verified","A":"Needs attention","P":"Pending"}


def result_matches(name, result, family):
    return (family is not None and result["version"]==family[name].get("version")
            and result["hash"]==family_fingerprint(family))


def parse_game_results(message,addons):
    message=message.strip()
    fields=message.split(";")
    if len(message)>768 or fields[0]!="MRF23" or not 2<=len(fields)<=1+len(GAME_REVIEW):
        raise ValueError("Copy a 0.23.0 result from /mrf provider review.")
    parsed={}
    for field in fields[1:]:
        match=re.fullmatch(r"([a-zA-Z_][a-zA-Z0-9_]*):([a-zA-Z0-9_.-]{1,48}):([0-9a-f]{16}):([VAP])",field)
        if not match or match[1] not in GAME_REVIEW or match[1] in parsed:
            raise ValueError("Invalid or repeated provider result. Copy the full string from WoW.")
        name,version,digest,code=match.groups()
        parsed[name]={"version":version,"hash":digest,"code":code}
    families=game_provider_families(addons)
    matched={name:result for name,result in parsed.items() if result_matches(name,result,families.get(name))}
    return matched, len(parsed)-len(matched)


def baseline_entries(addons):
    return {name:{"version":d.get("version",""),"hash":d.get("hash","")}
            for name,d in addons.items()}


def local_change(entry,old,has_baseline):
    if not entry:return "Absent"
    if not has_baseline:return "First scan"
    if not old:return "Added"
    if old["hash"]==entry["hash"]:return "Unchanged"
    if old["version"]==entry["version"]:return "Changed files at "+(entry["version"] or "unversioned")
    return "Changed from "+(old["version"] or "?")


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,*args):
        return None


def fetch(url,headers):
    request=urllib.request.Request(url,headers={"User-Agent":"MRF-Review/0.15",**headers})
    with urllib.request.build_opener(NoRedirect()).open(request,timeout=8) as response:
        return json.loads(response.read(5000000))


def version(v):
    if re.fullmatch(r"[vV]?\d+(?:\.\d+){0,4}",v):
        parts=tuple(map(int,v.lstrip("vV").split(".")))
        return parts+(0,)*(5-len(parts))


def compare(old,new):
    a,b=version(old),version(new)
    if not a or not b:
        return "Check manually"
    return "Newer listed" if b>a else "Same version" if a==b else "Local ahead"


def curse_version(files,game="1.60.1"):
    choices=[f for f in files if f.get("releaseType")==1 and game in f.get("gameVersions",[])]
    for f in sorted(choices,key=lambda x:x["fileDate"],reverse=True)[:1]:
        matches=re.findall(r"(?<![\d.])\d+(?:\.\d+){1,4}(?!\d)",f["fileName"].removesuffix(".zip"))
        if len(matches)==1 and not re.search(r"(?:alpha|beta|rc\d)",f["fileName"],re.I):
            return matches[0]
    return ""


def source_changes(root):
    refs=json.loads((HERE/"sources.json").read_text("utf8"))
    changes={}
    for name,entries in refs.items():
        if not (root/name).is_dir(): continue
        changes[name]=[]
        for path,digest in entries.items():
            file=root/name/path
            if not file.is_file() or file.is_symlink() or hashlib.sha256(file.read_bytes().replace(b"\r\n",b"\n")).hexdigest()!=digest:
                changes[name].append(path)
    return changes


def dependencies(m,*keys):
    return sorted({name for key in keys for name in re.split(r"[,\s]+",m.get(key,"")) if name})


def inspect_dependencies(current):
    names={k.casefold() for k in current}
    for entry in current.values():
        entry["missing"]=[name for name in entry.get("requires",[]) if name.casefold() not in names and not name.lower().startswith("blizzard_")]
        entry["client"]=[name for name in entry.get("requires",[]) if name.lower().startswith("blizzard_")]
        entry["absent_optional"]=[name for name in entry.get("optional",[]) if name.casefold() not in names]


def scan(root,progress=None):
    result={}
    for d in sorted(root.iterdir(),key=lambda x:x.name.lower()):
        if not d.is_dir() or d.is_symlink() or getattr(d,"is_junction",lambda:False)():
            continue
        manifests=sorted(d.glob("*.toc"),key=lambda p:p.name.lower())
        if not manifests:
            continue
        choices=[]
        for f in manifests:
            meta={k.lower():v.strip() for k,v in re.findall(r"^##\s*([^:\r\n]+):[ \t]*(.*)",f.read_text("utf-8-sig",errors="replace"),re.M)}
            rank=(bool(re.search(r"\b16001\b",meta.get("interface",""))),"forever" in f.stem.lower(),f.stem==d.name)
            choices.append((rank,meta))
        m=max(choices,key=lambda x:x[0])[1]
        if progress: progress(d.name)
        elif root==DEFAULT: print("Scanning",ascii(d.name),flush=True)
        digest=hashlib.sha256()
        for f in sorted(d.rglob("*")):
            if f.suffix.lower() in (".lua",".toc",".xml") and f.is_file() and not f.is_symlink():
                digest.update(f.relative_to(d).as_posix().encode()+b"\0"+hashlib.sha256(f.read_bytes()).digest())
        result[d.name]={"requires":dependencies(m,"dependencies","requireddeps","deps"),
                        "optional":dependencies(m,"optionaldeps"),"version":m.get("version",""),"cf":m.get("x-curse-project-id",""),
                        "hash":digest.hexdigest(),"interface":m.get("interface","")}
    inspect_dependencies(result)
    return result


def report(current,prior,online=False,changes=None,*,baseline=None,baseline_at=""):
    reference=prior if baseline is None else baseline
    changed_count=sum(local_change(current.get(n),reference.get(n),bool(reference)) not in ("Unchanged","First scan")
                      for n in set(current)|set(reference))
    batch=f"{changed_count} local differences • Comparison baseline {baseline_at or 'previous scan'}"
    key=os.getenv("MRF_CURSEFORGE_KEY") if online else None
    rows=[]
    for name in sorted(set(current)|set(reference)|set(PINS),key=lambda n:(n not in PINS,n.lower())):
        entry=current.get(name,{})
        old=prior.get(name)
        pin,cid,usage=PINS.get(name,("",entry.get("cf",""),""))
        local=entry.get("version","")
        change=local_change(entry,reference.get(name),bool(reference))
        check=provider_check(name)
        if check and change not in ("Unchanged","First scan"):
            usage=(usage+" • " if usage else "")+check
        latest,source,url="","No feed",""
        if name in SOURCES:
            url="https://www.curseforge.com/wow/addons/"+SOURCES[name]
        if name in GITHUB:
            url="https://github.com/"+GITHUB[name]+"/releases"
        elif not url and re.fullmatch("[0-9]{1,10}",cid):
            url="https://www.curseforge.com/projects/"+cid
        if pin:
            latest,source=pin,"CurseForge reference 2026-12-12"
        elif url:
            source="Manual review"
        try:
            if key and re.fullmatch("[0-9]{1,10}",cid):
                source="CurseForge • 1.60.1"
                data=fetch("https://api.curseforge.com/v1/mods/"+cid+"/files?gameVersion=1.60.1&pageSize=50",{"x-api-key":key})
                latest=curse_version(data["data"])
                if not latest: source+=" • no clear match"
            elif online and name in GITHUB:
                source="GitHub • verify flavor"
                latest=fetch("https://api.github.com/repos/"+GITHUB[name]+"/releases/latest",{})["tag_name"]
                if not isinstance(latest,str): raise ValueError()
        except (OSError,ValueError,KeyError,TypeError,AttributeError):
            latest,source="","Lookup failed"
        status=compare(local,latest) if entry else "Missing locally"
        if pin:
            usage+=" • embedded "+pin+" • "+compare(pin,latest)
            if changes is not None and name in changes:
                diff=changes[name]
                usage+=(" • Review "+", ".join(diff)) if diff else " • Tracked inputs match"
            if local and local!=pin: usage+=" • installed source differs"
        if entry:
            previous=(old or {}).get("feed","")
            if source.startswith(("GitHub","CurseForge •")) and latest:
                entry["feed"]=latest
                entry["feedSource"]=source
                if previous and previous!=latest and old.get("feedSource",source)==source:
                    change+=" • Feed was "+previous
            elif previous:
                entry["feed"]=previous
                entry["feedSource"]=old.get("feedSource",old.get("source",""))
            entry["status"]=status
            entry["reference"]=latest
            entry["source"]=source
            entry["change"]=change
            entry["providerCheck"]=check if change.startswith(("Changed","Added")) else ""
            entry["drift"]=(changes or {}).get(name,[])
        missing=", ".join(entry.get("missing",[]))
        optional=", ".join(entry.get("absent_optional",[]))
        client=", ".join(entry.get("client",[]))
        cells=[name,local or "—",change,latest or "—",status,usage,entry.get("interface","")[:80],missing or "—",optional or "—",client or "—"]
        link=html.escape(source)
        if url: link='<a rel="noreferrer" href="'+url+'">'+link+'</a>'
        rows.append("<tr>"+"".join("<td>"+html.escape(v)+"</td>" for v in cells)+"<td>"+link+"</td></tr>")
    return """<!doctype html><meta charset=utf-8><title>MRF Update Watch</title>
<style>body{background:#10161a;color:#eff4ed;font:15px system-ui;margin:3%}a,h1{color:#b1ec86}
td,th{padding:10px;text-align:left;border-bottom:1px solid #3b494c}th{background:#263837;position:sticky;top:0}
tr:hover{background:#243435}td:nth-child(6){color:#ffd28b}</style>
<h1>MRF / Update Watch</h1>"""+datetime.datetime.now().isoformat(timespec="minutes")+(" • Online checks requested" if online else " • Local scan")+"""
<p>"""+html.escape(batch)+"""</p>
<p>Changes compare Lua, TOC and XML with the review baseline. A version match does not establish compatibility.
Dependency checks use folder names, not enable state. Optional absences are informational. Missing or ambiguous versions require manual review. Tracked inputs compare against the project copy, including comments. Check Forever support and dependencies before updating. Embedded versions need separate review.</p>
<table><thead><tr><th>Addon</th><th>Installed</th><th>Local files</th><th>Reference</th><th>Comparison</th>
<th>MRF sources</th><th>Interface</th><th>Missing required</th><th>Optional absent</th><th>Verify in client</th><th>Source</th></tr></thead><tbody>"""+"".join(rows)+"</tbody></table>"


def refresh(root=DEFAULT,online=False,progress=None):
    root=root.resolve(strict=True)
    state=HERE/"inventory.json"
    previous=json.loads(state.read_text("utf8")) if state.exists() else {}
    current=scan(root,progress)
    if not current: raise ValueError("No addon manifests found")
    output=HERE/"Update Watch.html"
    draft=output.with_suffix(".html.tmp")
    if previous.get("root")!=str(root):
        previous={}
    prior=previous.get("addons",{})
    scanned_at=datetime.datetime.now().astimezone().isoformat(timespec="minutes")
    baseline=previous.get("baseline",baseline_entries(prior or current))
    baseline_at=previous.get("baselineAt",previous.get("scannedAt") or ("Prior inventory, date unavailable" if prior else scanned_at))
    draft.write_text(report(current,prior,online,source_changes(root),baseline=baseline,baseline_at=baseline_at),"utf8")
    temp=state.with_suffix(".tmp")
    temp.write_text(json.dumps({"root":str(root),"addons":current,"scannedAt":scanned_at,"baseline":baseline,"baselineAt":baseline_at,"removed":sorted(set(baseline)-set(current))}),"utf8")
    draft.replace(output)
    temp.replace(state)
    return current,output


def accept_baseline(root=DEFAULT):
    state=HERE/"inventory.json"
    saved=json.loads(state.read_text("utf8"))
    if Path(saved["root"])!=root.resolve(strict=True) or not saved.get("scannedAt") or not saved["addons"]:
        raise ValueError("Run a local scan for this installation first.")
    saved["baseline"]=baseline_entries(saved["addons"])
    saved["baselineAt"]=saved["scannedAt"]
    saved["removed"]=[]
    for entry in saved["addons"].values():
        entry["change"]="Unchanged"
        entry["providerCheck"]=""
    temp=state.with_suffix(".tmp")
    temp.write_text(json.dumps(saved),"utf8")
    temp.replace(state)
    return saved["addons"]


def main():
    p=argparse.ArgumentParser()
    p.add_argument("root",type=Path,nargs="?",default=DEFAULT)
    p.add_argument("--online",action="store_true")
    p.add_argument("--no-open",action="store_true")
    args=p.parse_args()
    current,output=refresh(args.root,args.online)
    print(len(current),"addons checked.",output)
    if not args.no_open: webbrowser.open(output.as_uri())


if __name__=="__main__": main()
