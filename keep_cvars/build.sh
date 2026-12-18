#!/bin/sh
# Cross-build keep_cvars.dll from Linux/macOS/WSL with clang + lld (no Windows SDK needed).
# On Windows with MSVC:  cl /O1 /GS- /LD keep_cvars.c /link /NODEFAULTLIB kernel32.lib /ENTRY:DllMain /MACHINE:X86
set -e
cd "$(dirname "$0")"
cat > kernel32.def <<'DEF'
LIBRARY kernel32.dll
EXPORTS
GetModuleHandleA@4
VirtualProtect@16
FlushInstructionCache@12
GetCurrentProcess@0
DisableThreadLibraryCalls@4
OutputDebugStringA@4
DEF
llvm-dlltool -m i386 --kill-at -d kernel32.def -l kernel32.lib
clang --target=i686-pc-windows-msvc -O2 -fno-stack-protector -ffreestanding -c keep_cvars.c -o keep_cvars.obj
lld-link /dll /entry:DllMain /nodefaultlib /machine:x86 /out:keep_cvars.dll keep_cvars.obj kernel32.lib
rm -f kernel32.def kernel32.lib keep_cvars.obj keep_cvars.exp keep_cvars.lib
ls -l keep_cvars.dll
