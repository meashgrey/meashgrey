# ES8336 speaker recovery

`audio-fix` repairs the two ES8336 DAC mixer switches, restores the hardware
`Headphone` playback attenuator to its top step, selects the laptop speakers,
unmutes them and moves existing PulseAudio-compatible playback streams to them.
A zero speaker volume is raised to 40%; an existing nonzero volume is preserved.
Run it as the logged-in user, without sudo.

```sh
audio-fix
audio-fix --check
```

`--check` is read-only and returns a nonzero status for disabled DAC paths, a
`Headphone` hardware volume below maximum, muted/zero-volume speakers or
inaccessible audio services. It reports the default output separately; a
Bluetooth default is not itself considered a fault. A successful check confirms
software state, not audible output or hardware health.

## Why the maximum volume can sound small

The ES8336 codec exposes two independent volume stages:

- the PipeWire sink volume, which the desktop UI controls, and
- the ALSA `Headphone` control, which is the hardware attenuator and the real
  ceiling on loudness.

`Headphone` has only four coarse steps: `0` = -48 dB, `1` = -24 dB,
`2` = -12 dB, `3` = 0 dB. PipeWire can report 100% while this control sits at a
lower step, so the maximum volume sounds much quieter than before. `audio-fix`
now treats any step below the top as a fault and resets it; the boot and resume
hooks do this automatically because ALSA state restoration can bring back the
old step.

The NixOS module in `../../modules/audio-fix.nix` installs the command and fixes
the DAC paths and hardware volume after ALSA state restoration at boot and on
resume. These automatic hooks do not change the selected output, software
volume or microphone. They take effect after switching to the updated NixOS
configuration. Manual repair works as soon as the package is installed.

The utility targets ALSA card ID `sofessx8336`, so it does not depend on numeric
card or PipeWire node IDs. It does not restart audio services or reset Bluetooth
pairings. Missing devices and unresponsive services are reported instead of
silently resetting them.
