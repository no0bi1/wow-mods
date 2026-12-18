# keep_cvars

A 2-byte patch, applied at load, that stops the 1.12 client from omitting
`SET` lines from `Config.wtf` when a cvar's value equals its built-in default.

## Root cause

When it saves settings (on exit) the client walks its cvar table and
writes one `SET name "value"` line per archived cvar. For each cvar it picks
the value (`+0x38` set value, else `+0x20` current, else `+0x30` default), then
compares it **as a string** against the default recorded at registration
(`+0x30`). If equal, the line is skipped: the next launch recreates the same
default anyway.

In the supplied client that code is at `0x63da21..0x63da9e`:

```
63da3c  mov  eax,[ebx+30h]      ; default string
63da41  je   63da53             ; no default -> write
63da4a  call strcmp-like(esi, eax, 7FFFFFFFh)
63da51  je   63da9e             ; equal to default -> SKIP the line   <-- patched
63da53  ... sprintf("SET %s \"%s\"") and write
```

So nothing is "purged" by a bug. The 21 missing cvars are exactly those whose
value equals the default registered in the binary (all 19 that were checked
against the registration table match; `ffxGlow` default is `"1"`):

| cvar | default | your value |
|---|---|---|
| horizonfarclip | 2112 | 2112 |
| baseMip, waterLOD | 0 | 0 |
| doodadAnim, mapShadows, mapObjOverbright, ffx, ffxGlow, ffxDeath, ffxRectangle, occlusion, showfootprints, bspcache | 1 | 1 |
| MaxLights | 4 | 4 |
| spellEffectLevel | 2 | 2 |
| footstepBias | 0.125 | 0.125 |
| M2UseThreads, M2UseShaders, M2UseZFill, M2UseClipPlanes, M2BatchDoodads | 1 | 1 |

Cvars that differ survive: `farclip` (350 vs 777), `frillDensity` (16 vs 256),
`shadowLevel` (1 vs 0), `M2Faster` (1 vs 3), `M2UsePixelShaders` (0 vs 1).
The comparison is textual, so `Gamma "1.000000"` (default `"1.0"`) is kept.

Consequence: dropped lines are **behaviourally harmless**, the client runs with
those values on the next start. This mod only matters if you want the lines to
stay visible/pinned in the file (for example, to survive a build whose defaults
differ, or so a shared Config.wtf is self-describing).

## What the DLL does

`DllMain` finds the main module's executable sections, searches for the byte
signature around the skip (wildcarding the call and string addresses), and if
it matches **exactly once**, replaces `74 4B` with `90 90`. Nothing else: no
hooks, no threads, no files. If the signature is missing or ambiguous it
patches nothing and writes a line to the debug output (`OutputDebugStringA`,
visible with DebugView).

Side effect: every archived cvar is written, including ones at default, so
Config.wtf grows from ~100 to ~200 lines. The client reads it back fine.

## Build

Needs only clang, lld and llvm-dlltool (Linux, macOS or WSL; no Windows SDK):

```sh
./build.sh          # produces keep_cvars.dll (32-bit)
```

With MSVC (x86 Native Tools prompt):

```bat
cl /O1 /GS- /LD keep_cvars.c /link /NODEFAULTLIB kernel32.lib /ENTRY:DllMain /MACHINE:X86
```

## Install

Copy `keep_cvars.dll` next to the other mods and add `keep_cvars.dll` to
`dlls.txt` (any position; it touches only the Config.wtf writer, which no
other listed mod patches).

## Test plan

1. Back up `WTF/Config.wtf`.
2. Add `keep_cvars.dll` to `dlls.txt`, launch, log in, change nothing, exit
   cleanly through the game menu.
3. Open `Config.wtf`: all 21 listed cvars (e.g. `horizonfarclip "2112"`,
   `M2UseThreads "1"`) are present, and values that differed before are
   unchanged.
4. Remove the DLL from `dlls.txt`, launch and exit again: the 21 lines
   disappear again (confirms the DLL is what keeps them).
5. Optional: attach DebugView and confirm the `keep_cvars: patched ...` line.
6. If the line says `signature not found`, the client differs from the one this
   was written against; send the exe and the offset can be re-derived.
