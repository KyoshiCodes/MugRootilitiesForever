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
    assert "Changed from 6.14.0" in updates.report(two,one)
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
