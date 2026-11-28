# WorkFlowTH

A small Windows installer for shared Codex instructions and private preferences in a Unity game jam.

## Install

1. Install Git for Windows. Clone this repository outside the game repository, or download its files together.
2. On each teammate's PC, drag the Unity project folder onto `Setup.bat`. Alternatively, double-click the batch file and enter the project path. The target must be in a Git working tree and contain `Assets`, `Packages` and `ProjectSettings/ProjectVersion.txt`.
3. One teammate commits the installed `AGENTS.md` and shared `WorkFlowTH/` files in the game repository. Each teammate runs Setup once per clone to configure their private directory.
4. Open the Unity project root in Codex and start a new chat.

From a terminal, run `Setup.bat "D:\Games\Jam Game"`. The installer uses Windows PowerShell and Git. It accepts a Unity project nested inside a larger Git repository.

## Contents

- [ProjectFiles/AGENTS.md](ProjectFiles/AGENTS.md) contains the shared team agreement.
- [ProjectFiles/WorkFlowTH/Map.md](ProjectFiles/WorkFlowTH/Map.md) indexes the installed documents and materials.
- Setup creates `WorkFlowTH/Local/LocalAgent.md` and `WorkFlowTH/Local/Temp/` on each PC after verifying the Git exclusion.
- `WorkFlowTH/Temp/` holds materials selected for sharing. Commit selected files there. Reinstalling preserves files in both Temp directories.

## Update

Update a cloned distribution with `git pull --ff-only`, then run Setup again. It installs missing files and skips matching files. If an installed shared file differs, Setup lists the conflicts before copying anything. Review the installed and incoming files, reconcile the shared changes in the game repository, then rerun Setup. Keep durable changes to team guidance in this distribution's `ProjectFiles/`.

Check the local exclusion from the Unity project root with `git check-ignore -v -- WorkFlowTH/Local/LocalAgent.md`. The reported rule should cover the personal directory. An existing tracked private file must be reviewed before setup can proceed.
