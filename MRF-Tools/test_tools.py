"""Offline checks. Never contact a guild or remote service."""
import tempfile
from pathlib import Path
from unittest.mock import patch
from discord_desk import action
import updates

guild,room,user="1"*18,"2"*18,"3"*18
calls=[]
def fake(token,method,path,payload=None):
    calls.append((method,path,payload))
    if path.endswith("/channels"): return [{"id":room,"type":2,"name":"Raid"}]
    if "/voice-states/" in path: return {"channel_id":room}
    if "/members/" in path: return {"user":{"username":"Tester"}}
    if path.endswith("/scheduled-events"): return [{"id":user,"scheduled_start_time":"Now","name":"Raid"}]
    if path.endswith("limit=25"): return [{"id":user,"author":{"username":"Member"}}]
    return {"guild_id":guild,"id":room,"type":0,"name":"Test"}

def run(op): return action("fixture",guild,room,op,user,"@everyone","👍",fake)

for op in ("Member","Read","Voice","Events","Channels"): assert run(op)
run("Send")
assert calls[-1]==("POST",f"/channels/{room}/messages",{"content":"@everyone","allowed_mentions":{"parse":[]}})
run("React")
assert calls[-1][0]=="PUT" and calls[-1][1].endswith("/%F0%9F%91%8D/@me")
try: action("fixture",user,room,"Send",text="test",api=fake)
except ValueError: pass
else: raise AssertionError("wrong guild")
assert calls[-1][0]=="GET"
assert updates.compare("v1.9","1.10")=="Newer listed"
assert updates.compare("1.0-beta","1.0")=="Check manually"
item=dict(fileName="OneForAll-6.15.0.zip",releaseType=1,fileDate="2026-12-12",gameVersions=["1.60.1"])
assert updates.curse_version([item,dict(item,releaseType=2),dict(item,gameVersions=["12.0"])])=="6.15.0"
with tempfile.TemporaryDirectory() as t:
    d=Path(t)/"OneForAll"
    d.mkdir()
    (d/"OneForAll.toc").write_text("## Version: 6.14.0\n## Interface: 16001")
    one=updates.scan(d.parent)
    (d/"Main.lua").write_text("local a=1")
    two=updates.scan(d.parent)
    assert "Changed files at 6.14.0" in updates.report(two,one)
    with patch.dict("os.environ",MRF_CURSEFORGE_KEY="test"), patch("updates.fetch",return_value={"data":[item]}):
        assert "embedded 6.14.0 • Newer listed" in updates.report(two,one,True)
    with patch("updates.fetch",side_effect=OSError):
        assert "Lookup failed" in updates.report({"Capping":{}},{},True)
print("Offline update inventory, comparison, release filtering, Discord reads and explicit actions passed.")

from companion import player_url, load_player
assert player_url("https://youtu.be/abcdefghijk").endswith("#link=https%3A%2F%2Fyoutu.be%2Fabcdefghijk")
try: player_url("https://example.com")
except ValueError: pass
else: raise AssertionError("unexpected provider")
assert load_player().HOST==("127.0.0.1",18746)
with tempfile.TemporaryDirectory() as t:
    root=Path(t)
    d=root/"Example"
    d.mkdir()
    (d/"Example.toc").write_text("## Dependencies: Library, Missing, Blizzard_Unit\n## OptionalDeps: Optional\n")
    lib=root/"library"
    lib.mkdir()
    (lib/"library.toc").write_text("## Version: 1.0")
    item=updates.scan(root)["Example"]
    assert item["client"]==["Blizzard_Unit"] and item["missing"]==["Missing"] and item["absent_optional"]==["Optional"]
    with patch("updates.fetch",return_value={"tag_name":"v2.3.1"}):
        report=updates.report({"Capping":{"version":"v2.2.0","hash":"a"}},{"Capping":{"hash":"a","version":"v2.2.0","feed":"v2.2.1"}},True)
        assert "Feed was v2.2.1" in report and "Newer listed" in report
print("Companion link, dependency and release change checks passed.")
import library
text=library.HEADER+"\nR1\tMarsh\t\t1200\t100\t-4000\t0\t20\t12\t40\nR2\tHills\t10\t600\t150\t5000\t9000\t30\t8\t10\n"
rows=library.parse_runs(text)
sums,rates=library.totals(rows)
assert sums["seconds"]==1800 and rates["xp"]==500 and rates["net"]==2000
for bad in ("not an export",library.HEADER,text.replace("1200","nan"),text.replace("1200","-1")):
    try: library.parse_runs(bad)
    except ValueError: pass
    else: raise AssertionError(bad)
data={"Test":{"missing":["Core"],"client":["Blizzard_Map"],"status":"Newer listed","reference":"v2"}}
assert len(library.notifications(data))==3
with tempfile.TemporaryDirectory() as t:
    root=Path(t).resolve()/"Interface"/"AddOns"
    name="HunterForever"
    mrf=root/"MugRootilitiesForever"
    (mrf/"Modules"/name).mkdir(parents=True)
    (mrf/"Modules"/name/"Core.lua").write_text("-- fixture")
    meta=mrf/"MugRootilitiesForever.toc"
    meta.write_text("## Dependencies: HunterForever")
    (root/name).mkdir()
    (root/name/(name+".toc")).write_text("## Version: 1")
    with patch.object(updates,"DEFAULT",root),patch.object(library,"closed",return_value=True):
        for candidate in ("../HunterForever","MugRootilitiesForever",name):
            try: library.park(candidate)
            except ValueError: pass
            else: raise AssertionError("unsafe move")
        meta.write_text("## OptionalDeps: HunterForever")
        with patch.object(library,"closed",return_value=False):
            try: library.park(name)
            except ValueError: pass
            else: raise AssertionError("client not closed")
        parked=library.park(name)
        assert parked.is_dir() and not (root/name).exists()
        (root/name).mkdir()
        try: library.park(name,True)
        except ValueError: pass
        else: raise AssertionError("overwrite")
        (root/name).rmdir()
        assert library.park(name,True)==root/name
print("0.15.0 safe session parsing, weighted rates, notices, retirement gates and round trip passed.")

import charts
history=[]
def fixture(seconds,net):
    return dict(seconds=seconds,net=net,income=0,items=0,kills=0,rep=0,xp=100)
sample=[fixture(1800,30000),fixture(5400,-10000),fixture(0,20000)]
assert charts.rates(sample)["net"]==1 and charts.rates(sample)["xp"]==100
assert charts.rates([fixture(0,500)])["net"] is None
for i in range(30):
    charts.snapshot(history,[fixture(3600,-10000*i)])
charts.snapshot(history,[fixture(3600,-290000)])
assert len(history)==24 and history[0]["rates"]["net"]==-6
print("0.16.0 comparison rates, gaps, history cap and duplicate imports passed.")
runs=[dict(fixture(1800,10000),title="Private",farm="Secret")]*3+[fixture(3600,-10000)]*3
assert "+3.00 net g/h" in library.session_trend(runs)
draft=library.run_draft(runs+[fixture(0,10000)])
assert "6 timed runs" in draft and "Private" not in draft and "Secret" not in draft and "+0.00 net gold" in draft
assert not library.run_draft([fixture(0,10000)])
assert library.category("Missing required")=="Dependencies"
print("0.19.0 session trends, anonymous drafts and maintenance categories passed.")

with tempfile.TemporaryDirectory() as tmp:
    root=Path(tmp)
    provider=root/"OpenXP"
    provider.mkdir()
    (provider/"OpenXP.toc").write_text("## Version: 1.0")
    with patch.object(updates,"HERE",root), patch.object(updates,"source_changes",return_value={}):
        first,_=updates.refresh(root)
        (provider/"New.lua").write_text("-- same version change")
        second,_=updates.refresh(root)
        third,_=updates.refresh(root)
        assert second["OpenXP"]["change"]==third["OpenXP"]["change"]=="Changed files at 1.0"
        assert third["OpenXP"]["providerCheck"]
        assert library.category("Provider check • Check a guide")=="Providers"
        updates.accept_baseline(root)
        reviewed,_=updates.refresh(root)
        assert reviewed["OpenXP"]["change"]=="Unchanged" and not reviewed["OpenXP"]["providerCheck"]
print("0.21.0 preserves same-version provider findings across scans until baseline acceptance.")

base={"OpenXP":{"version":"2.0.17","hash":"main"},
      "OpenXP_deDE":{"version":"2.0.17","hash":"old","providerCheck":"Check"},
      "QuestieDB":{"version":"1.1.14","hash":"db","providerCheck":"Check"},
      "Unsupported":{"version":"1.0","hash":"other","providerCheck":"Check"}}
old=updates.game_review_batch(base)
assert old.startswith("MRF22;QuestieDB:1.1.14:") and "OpenXP:2.0.17:" in old
assert "OpenXP_deDE" not in old and "Unsupported" not in old
base["OpenXP_deDE"]["hash"]="new"
new=updates.game_review_batch(base)
assert old.split(";")[1]==new.split(";")[1] and old!=new
assert not updates.game_review_batch({"QuestieDB":{"version":"bad;payload","providerCheck":"Check"}})
print("0.22.0 provider export groups submodules and fingerprints changes.")

rows=old.split(";")[1:]
batch="MRF23;"+rows[0]+":A;"+rows[1]+":V"
matched,stale=updates.parse_game_results(batch,base)
assert stale==1 and matched["QuestieDB"]["code"]=="A" and "OpenXP" not in matched
assert updates.parse_game_results("MRF23;"+new.split(";")[2]+":P",base)[0]["OpenXP"]["code"]=="P"
for invalid in ("MRF23",batch+";",batch+";"+rows[0]+":P",batch.replace(":A",":unknown"),"MRF22;"+rows[0]):
    try: updates.parse_game_results(invalid,base)
    except ValueError: pass
    else: raise AssertionError(invalid)
print("0.23.0 imports matching results, skips stale families and rejects malformed batches.")

assert updates.game_review_batch(base,matched,"Needs attention")=="MRF24;"+rows[0]
assert updates.game_review_batch(base,matched,"Pending")=="MRF24;"+new.split(";")[2]
verified={**matched,**updates.parse_game_results("MRF23;"+new.split(";")[2]+":V",base)[0]}
assert not updates.game_review_batch(base,verified,"Pending")
assert updates.game_review_batch(base,verified,"All")==new
long={name:{"version":"1"*48,"hash":"x","providerCheck":"Check"} for name in updates.GAME_REVIEW}
all_long=updates.game_review_batch(long)
assert 512<len(all_long)<=768
long_results="MRF23;"+";".join(row+":V" for row in all_long.split(";")[1:])
assert len(updates.parse_game_results(long_results,long)[0])==len(long)
print("0.24.0 selective exports, stale results and maximum-size provider batches passed.")
