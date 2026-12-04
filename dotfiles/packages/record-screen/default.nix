{
  lib,
  writeShellApplication,
  wf-recorder,
  coreutils,
  gnused,
  gawk,
}:

writeShellApplication {
  name = "record-screen";

  runtimeInputs = [
    wf-recorder
    coreutils
    gnused
    gawk
  ];

  # The script calls `dms ipc call toast` / `notify-send` through `command -v`
  # and degrades to stderr, so DMS and libnotify are deliberately NOT
  # runtime dependencies.
  text = builtins.readFile ../../scripts/record-screen.sh;

  meta = {
    description = "Toggle screen recording with wf-recorder on wlroots/Niri";
    license = lib.licenses.mit;
    mainProgram = "record-screen";
    platforms = lib.platforms.linux;
  };
}
