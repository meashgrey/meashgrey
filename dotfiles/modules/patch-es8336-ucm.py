#!/usr/bin/env python3
"""Patch the ES8336 UCM Speaker device for the Huawei NbF-XX speakers.

The speakers are muxed onto the shared headphone output, so the Speaker device
must open the headphone switch. The speaker amplifier (a Huawei HWSP0001 with
no Linux driver) is initialised by the BIOS once at cold boot and is powered
when the ES8336 "Speaker Switch" is OFF: the amplifier enable is inverted.

The stock profile sets that switch ON, which mutes the amplifier, so the sound
lasts only a moment. Set it OFF instead; if it is already off this is a no-op,
otherwise it drives the amplifier up.
"""

import re
import sys

NEW = '''SectionDevice."Speaker" {
\tComment "Speakers"

\tConflictingDevice [
\t\t"Headphones"
\t]

\tEnableSequence [
\t\t# The speakers are muxed onto the shared headphone output, so its
\t\t# switch must be on. The speaker amplifier is enable-inverted: the
\t\t# "Speaker Switch" must be OFF to power it.
\t\tcset "name='Headphone Switch' on"
\t\tcset "name='Speaker Switch' off"
\t]

\tDisableSequence [
\t\tcset "name='Speaker Switch' off"
\t]

\tValue {
\t\tPlaybackPriority 100
\t\tPlaybackPCM "hw:${CardId}"
\t\t# The es8316 only has a HP-amp which is muxed to the speaker
\t\t# or to the headpones output
\t\tPlaybackMixerElem "Headphone Mixer"
\t\tPlaybackMasterElem "DAC"
\t}
}'''


def main() -> int:
    path = sys.argv[1]
    with open(path) as f:
        src = f.read()
    pattern = re.compile(r'SectionDevice\."Speaker" \{.*?\n\}', re.S)
    out, n = pattern.subn(NEW, src, count=1)
    if n != 1:
        sys.exit(f"expected exactly one Speaker device in {path}, found {n}")
    with open(path, "w") as f:
        f.write(out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
