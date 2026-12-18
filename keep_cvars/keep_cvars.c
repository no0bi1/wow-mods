/*
 * keep_cvars.dll - stop the 1.12 client from dropping Config.wtf lines.
 *
 * Why lines go missing
 * --------------------
 * When Config.wtf is written, the client walks its cvar table and, for each
 * archived cvar, compares the current value with the default string recorded
 * at registration (cvar+0x30).  If the strings are identical (strcmp-style,
 * so "1" != "1.0") the cvar is skipped, on the theory that the next launch
 * will fall back to the same default.  That is why only cvars whose value
 * equals the built-in default vanish (horizonfarclip 2112, ffx 1, M2UseThreads
 * 1, ...) while cvars that differ (farclip 777, M2UsePixelShaders 1, M2Faster
 * 3, ...) survive.
 *
 * What this DLL does
 * ------------------
 * The skip is one conditional jump (`je` over the SET writer, 2 bytes: 74 4B)
 * right after the strcmp.  We locate it by byte signature in the main module's
 * .text and replace it with two NOPs, so every archived cvar is written.
 * No hooks, no detours, nothing at runtime after DllMain returns.
 *
 * Safe by construction: the patch is applied only if the signature matches
 * exactly once; otherwise nothing is touched and the reason is logged.
 *
 * Freestanding build (no CRT), see README.md.
 */
#include <stddef.h>

typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned long u32;
typedef void *HANDLE;
typedef int BOOL;

#define WINAPI __stdcall
#define DECLSPEC_IMPORT __declspec(dllimport)

DECLSPEC_IMPORT HANDLE WINAPI GetModuleHandleA(const char *);
DECLSPEC_IMPORT BOOL WINAPI VirtualProtect(void *, size_t, u32, u32 *);
DECLSPEC_IMPORT BOOL WINAPI FlushInstructionCache(HANDLE, const void *, size_t);
DECLSPEC_IMPORT HANDLE WINAPI GetCurrentProcess(void);
DECLSPEC_IMPORT BOOL WINAPI DisableThreadLibraryCalls(HANDLE);
DECLSPEC_IMPORT void WINAPI OutputDebugStringA(const char *);

#define PAGE_EXECUTE_READWRITE 0x40

/*
 * Code in the 5875 client (offsets inside the signature):
 *   8B 43 30            mov  eax,[ebx+30h]     ; default-value string
 *   85 C0               test eax,eax
 *   74 10               je   +10h              ; no default recorded -> write
 *   68 FF FF FF 7F      push 7FFFFFFFh
 *   50                  push eax
 *   56                  push esi               ; value string
 *   E8 ?? ?? ?? ??      call strcmp-like
 *   85 C0               test eax,eax
 *   74 4B               je   skip              ; equal to default -> SKIP  <-- patched
 *   8B 43 14            mov  eax,[ebx+14h]     ; name
 *   56 50 68 ?? ?? ?? ??push esi, eax, "SET %s \"%s\""
 */
static const u8 SIG[] = {0x8B, 0x43, 0x30, 0x85, 0xC0, 0x74, 0x10, 0x68, 0xFF, 0xFF,
                         0xFF, 0x7F, 0x50, 0x56, 0xE8, 0,    0,    0,    0,    0x85,
                         0xC0, 0x74, 0x4B, 0x8B, 0x43, 0x14, 0x56, 0x50, 0x68};
static const u8 MASK[] = {1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 1,
                          1, 1, 1, 1, 1, 1, 1, 1, 1};
#define SIG_LEN ((size_t)sizeof(SIG))
#define PATCH_OFF 21 /* the `74 4B` */

static void log_msg(const char *s) { OutputDebugStringA(s); }

static BOOL match_at(const u8 *p) {
  for (size_t i = 0; i < SIG_LEN; i++)
    if (MASK[i] && p[i] != SIG[i])
      return 0;
  return 1;
}

static void apply(void) {
  u8 *base = (u8 *)GetModuleHandleA(0);
  if (!base || *(u16 *)base != 0x5A4D) {
    log_msg("keep_cvars: no module\n");
    return;
  }
  u8 *nt = base + *(u32 *)(base + 0x3C);
  u16 nsec = *(u16 *)(nt + 6);
  u16 optsz = *(u16 *)(nt + 20);
  u8 *sec = nt + 24 + optsz;

  u8 *hit = 0;
  int hits = 0;
  for (u16 s = 0; s < nsec; s++, sec += 40) {
    u32 chars = *(u32 *)(sec + 36);
    if (!(chars & 0x20000000)) /* IMAGE_SCN_MEM_EXECUTE */
      continue;
    u8 *start = base + *(u32 *)(sec + 12);
    u32 size = *(u32 *)(sec + 8);
    if (size < SIG_LEN)
      continue;
    for (u32 i = 0; i + SIG_LEN <= size; i++) {
      if (start[i] == SIG[0] && match_at(start + i)) {
        hit = start + i;
        hits++;
      }
    }
  }
  if (hits != 1) {
    log_msg(hits ? "keep_cvars: signature not unique, not patching\n"
                 : "keep_cvars: signature not found, not patching\n");
    return;
  }
  u8 *p = hit + PATCH_OFF;
  u32 old;
  if (!VirtualProtect(p, 2, PAGE_EXECUTE_READWRITE, &old)) {
    log_msg("keep_cvars: VirtualProtect failed\n");
    return;
  }
  p[0] = 0x90;
  p[1] = 0x90;
  VirtualProtect(p, 2, old, &old);
  FlushInstructionCache(GetCurrentProcess(), p, 2);
  log_msg("keep_cvars: patched Config.wtf writer, default-valued cvars are kept\n");
}

BOOL WINAPI DllMain(HANDLE inst, u32 reason, void *reserved) {
  (void)reserved;
  if (reason == 1) { /* DLL_PROCESS_ATTACH */
    DisableThreadLibraryCalls(inst);
    apply();
  }
  return 1;
}
