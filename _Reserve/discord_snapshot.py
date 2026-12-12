"""Optional, manual Discord widget reader. Run only for a guild with an enabled public widget."""
import argparse, datetime, json, re, urllib.request
from pathlib import Path

def render(guild, data):
    if not re.fullmatch(r'[0-9]{15,21}', guild) or str(data.get('id')) != guild:
        raise ValueError('Discord server ID mismatch.')
    count = data.get('presence_count')
    if type(count) is not int or not 0 <= count <= 1000000000:
        raise ValueError('Invalid online count.')
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%d %H:%M')
    members = [m for m in data.get("members", []) if isinstance(m, dict)]
    channels = []
    for ch in data.get("channels", []):
        if not isinstance(ch, dict):
            continue
        cid = str(ch.get("id"))
        if not re.fullmatch(r"[0-9]{15,21}", cid):
            continue
        # Encoding every byte as a decimal escape keeps widget text out of Lua syntax.
        title = str(ch.get("name", "")).replace("|", "").strip()
        title = "".join(c for c in title if c.isprintable())[:48] or "Voice"
        escaped = "".join("\\%03d" % b for b in title.encode("utf8"))
        online = sum(str(m.get("channel_id")) == cid for m in members)
        channels.append('{id="%s",name="%s",online=%d}' % (cid, escaped, online))
    return ('local _,M=...\nM.snapshot={id="%s",online=%d,utc="%s",channels={%s}}\n'
            % (guild, count, stamp, ",".join(channels[:50])))

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('guild_id')
    parser.add_argument('addon_folder',type=Path)
    args=parser.parse_args()
    target=args.addon_folder.resolve(strict=True)
    if target.name!='MugRootilitiesForever' or not (target/'MugRootilitiesForever.toc').is_file():
        parser.error('Choose the installed MugRootilitiesForever folder.')
    if not re.fullmatch(r'[0-9]{15,21}',args.guild_id):
        parser.error('Enter a numeric server ID only.')
    url=f'https://discord.com/api/v10/guilds/{args.guild_id}/widget.json'
    with urllib.request.urlopen(url,timeout=12) as response:
        record=render(args.guild_id,json.loads(response.read(2000000)))
    file=target/'GuildSnapshot.lua'
    if file.is_symlink() or not file.is_file():
        parser.error('Expected a regular GuildSnapshot.lua.')
    file.write_text(record,encoding='utf-8')
    print('Snapshot updated. Restart the client to load the new count.')

if __name__=='__main__':
    main()
