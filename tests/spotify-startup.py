"""Exercise the launcher with dummy audio and controller binaries only."""
import os, subprocess, tempfile, sys, re
from pathlib import Path
launcher=Path(sys.argv[1]).resolve()
with tempfile.TemporaryDirectory() as td:
    root=Path(td)
    home=root/'home'
    base=home/'.local/share/gtelwifi-spotify'
    bindir=home/'.local/bin'
    env=dict(HOME=str(home),PATH=str(bindir)+':/usr/bin:/bin',TMPDIR=td)
    def put(path,text):
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_text(text)
        path.chmod(0o700)
    for lib in ['libs/libpulse.so.0','libs/libpipewire-0.3.so.0','pulse/usr/lib/pulseaudio/modules/module-alsa-sink.so','soloist']:
        put(base/lib,'')
    put(home/'.config/gtelwifi-spotify/api-key','dummy-fixture-only\n')
    put(home/'.cache/gtelwifi/audio-route','bt:02:00:00:00:00:01\n')
    put(base/'glibc/ld-linux-armhf.so.3','#!/bin/sh\nexec sleep 3\n')
    put(base/'pulse/usr/bin/pulseaudio','#!/bin/sh\nexec sleep 15\n')
    put(bindir/'pgrep','#!/bin/sh\nexit 1\n')
    put(bindir/'pactl','#!/bin/sh\nexit 0\n')
    put(bindir/'aplay','#!/bin/sh\nexit 1\n')
    put(bindir/'gtelwifi-soloist-ctl','#!/bin/sh\necho dummy-output; echo "  logged in: yes"; echo "  active device: yes"\nexit 0\n')
    for mode in ('ready','timeout','failed'):
        if mode=='timeout':
            put(bindir/'gtelwifi-soloist-ctl','#!/bin/sh\nexit 1\n')
            put(bindir/'sleep','#!/bin/sh\nexec /bin/sleep 0.1\n')
            put(base/'glibc/ld-linux-armhf.so.3','#!/bin/sh\nexec /bin/sleep 2\n')
            put(base/'pulse/usr/bin/pulseaudio','#!/bin/sh\nexec /bin/sleep 15\n')
        if mode=='failed':
            put(bindir/'pactl','#!/bin/sh\nexit 1\n')
        result=subprocess.run(['sh',str(launcher)],env=env,cwd=td,stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=12)
        path=home/'.cache/gtelwifi-media/spotify-startup'
        assert path.resolve().is_relative_to(root)
        assert path.stat().st_mode & 0o077 == 0
        rows=path.read_text().splitlines()
        assert all(re.fullmatch(r'[0-9]+ (start|bluetooth|pulse_ready|pulse_failed|control_ready|control_timeout|logged_in|device_active|observation_end|bridge_retry|exit)',r) for r in rows)
        events=[r.split()[1] for r in rows]
        assert events.count('bridge_retry')==1 and events[-1]=='exit'
        assert ('pulse_failed' if mode=='failed' else 'pulse_ready') in events
        assert ('control_ready' in events)==(mode=='ready')
        assert ('control_timeout' in events)==(mode=='timeout')
        assert (result.returncode==0)==(mode!='failed')
        assert ('logged_in' in events)==('device_active' in events)==(mode=='ready')
        print(mode,events)
