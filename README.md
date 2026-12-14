## macOS hardware volume (this fork)

This fork adds `-V` on macOS: LMS volume changes set the output device's own
hardware volume through CoreAudio, instead of squeezelite applying digital gain.
Audio leaves squeezelite at full level and the DAC does the attenuation.

It works with any CoreAudio output device that exposes a settable volume control
(most USB DACs do) and only touches the device selected with `-o`; the system
default output is not changed. If the device has no volume control, squeezelite
logs a warning and falls back to software volume.

Build against Homebrew libraries and run:

```
brew install portaudio flac mad mpg123 libvorbis faad2 opusfile libsoxr openssl@3 ffmpeg
make -f Makefile.brew
./squeezelite -l                      # list output devices
./squeezelite -o "<device name>" -n "<player name>" -s <lms-host> -m <mac> -V -a :0
```

To run it all the time, install it as a LaunchAgent with the same arguments:

```
macos/install-launchagent.sh -o "<device name>" -n "<player name>" -s <lms-host> -m <mac> -V -a :0
macos/install-launchagent.sh --uninstall
```

The binary is copied to `~/.local/bin`, so rebuilding doesn't affect the service
(run the script again to update it). It starts at login and launchd restarts it if it
exits. It starts through `macos/squeezelite-launch.sh`, which checks the `-o` device is
present first: if it isn't, it logs that once and exits, and launchd tries again every
10 minutes. If the device is unplugged while running, squeezelite waits for it to return
and re-applies the LMS volume when it does. Logs go to `~/Library/Logs/squeezelite.log`.

`-a :0` stops macOS resampling: by default squeezelite opens the device in CoreAudio
"PlayNice" mode, which leaves the DAC at its current sample rate and converts
everything to it (a 96 kHz track played at 44.1 kHz). With `:0` the device is
switched to each track's sample rate. The first value is the latency in ms; empty
means the default.

macOS may hide the network card's MAC address from programs (reporting
`02:00:00:00:00:00`), so pass the real one with `-m` for a stable player ID.
Find it with `networksetup -listallhardwareports`.

---

Squeezelite v2.0.x, Copyright 2012-2015 Adrian Smith, 2015-2026 Ralph Irving.<br>
<br>
See the squeezelite manpage for usage details.<br>
https://ralph-irving.github.io/squeezelite.html<br>
<br>
This program is free software: you can redistribute it and/or modify<br>
it under the terms of the GNU General Public License as published by<br>
the Free Software Foundation, either version 3 of the License, or<br>
(at your option) any later version.<br>
<br>
This program is distributed in the hope that it will be useful,<br>
but WITHOUT ANY WARRANTY; without even the implied warranty of<br>
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the<br>
GNU General Public License for more details.<br>
<br>
You should have received a copy of the GNU General Public License<br>
along with this program.  If not, see <http://www.gnu.org/licenses/>.<br>
<br>
Additional permission under GNU GPL version 3 section 7<br>
<br>
If you modify this program, or any covered work, by linking or
combining it with OpenSSL (or a modified version of that library),
containing parts covered by the terms of The OpenSSL Project, the
licensors of this program grant you additional permission to convey
the resulting work. {Corresponding source for a non-source form of
such a combination shall include the source code for the parts of
OpenSSL used as well as that of the covered work.}<br>
<br>
Contains dsd2pcm library Copyright 2009, 2011 Sebastian Gesemann which<br>
is subject to its own license.<br>
<br>
Contains the Daphile Project full dsd patch Copyright 2013-2017 Daphile,<br>
which is subject to its own license.<br>
<br>
Option to allow server side upsampling for PCM streams (-W) from<br>
squeezelite-R2 (c) Marco Curti 2015, marcoc1712@gmail.com.<br>
<br>
This software uses libraries from the FFmpeg project under<br>
the LGPLv2.1 and its source can be downloaded from<br>
https://sourceforge.net/projects/lmsclients/files/source/<br>
