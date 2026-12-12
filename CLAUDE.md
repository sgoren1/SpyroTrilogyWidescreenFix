# CLAUDE.md – Spyro Ultrawide (project context / handoff)

This file is the full context of the project, written at the end of the conversation in which it was built. Claude Code reads it automatically.

## Goal and constraints

- Native-looking 21:9 (and 32:9) for **Spyro Reignited Trilogy, Steam version, Windows**. Owner's screen: 3440x1440.
- Owner's hard constraint: **no third-party executable or DLL** (no Flawless Widescreen, no ASI loader). Everything must stay a readable script.
- Nothing written to the game folder. Memory patching only, at runtime.
- UI and log in English. The settings JSON format must not change.

## Files

| File | Role |
|---|---|
| `SpyroUltrawide_Launcher.ps1` | Everything: patch definitions, memory search/write (C# via `Add-Type`), WinForms settings window, `-Auto` headless mode. |
| `Spyro_Ultrawide.bat` | Opens the settings window (`powershell -STA -WindowStyle Hidden`). |
| `Spyro_Auto.bat` | For Steam launch options `"PATH\Spyro_Auto.bat" %command%`: starts the script with `-Auto` in the background, then `start "" %*` (the game). |
| `SpyroUltrawide.json` | Settings (created at runtime, git-ignored): `{ "Bars": true, "Fov": true, "Extra": 30 }`. `Extra` = 0..30 (% extra FOV), default 30. |
| `SpyroUltrawide.log` | Log (created at runtime, git-ignored). |

## Status

Working and validated by the owner in game at 3440x1440:
- black bars removed in gameplay, Hor+ FOV correct, settings window OK, live toggles OK;
- automatic start from Steam launch options OK (after unblocking the files: Mark of the Web).

## Game facts

- Steam appid **996580**. Real process: `Falcon\Binaries\Win64\Spyro-Win64-Shipping.exe` (58 MB). `Spyro.exe` in the root is a 500 KB stub.
- Unreal Engine 4, built **without RTTI** (no class names from vtables).
- The `.text` section is **encrypted on disk** (SteamStub DRM, `.bind` section, entropy 8.0). Signatures can only be found in memory after the game starts (it is decrypted within ~1 s). A static patch of the exe is therefore impossible without unpacking the DRM (rejected).
- User config: `%LOCALAPPDATA%\Falcon\Saved\Config\WindowsNoEditor\Engine.ini`. Version 1 added `[/script/engine.localplayer] AspectRatioAxisConstraint=AspectRatio_MaintainYFOV`; it had no visible effect (camera was constrained) and would make the FOV far too wide once unconstrained. v2/v3 remove that exact line if present.

## The three patches

RVAs are for the current Steam build (module base varies with ASLR). The script finds them by signature, requires exactly one hit each, verifies the original bytes, then writes while the process is suspended (`NtSuspendProcess` / `NtResumeProcess`).

### BB1 – camera aspect constraint (RVA 0x125F3BA, 1 byte)
- Function at RVA ~0x125F3A0 is `FMinimalViewInfo::CalculateProjectionMatrixGivenView` (UE4). Only two direct callers: 0xF69615 and 0x1450F7B (`ULocalPlayer` projection data).
- Signature `F6 41 2C 01 49 8B D9` = `test byte ptr [rcx+2Ch], 1` (`bConstrainAspectRatio`). Patch offset +3: `01` → `00`. The test is always false, so the unconstrained path is always taken.
- FMinimalViewInfo layout seen here: FOV +0x18, OrthoWidth +0x1C, near +0x20, far +0x24, AspectRatio +0x28, bConstrainAspectRatio +0x2C, ProjectionMode +0x30.
- **BB1 alone does nothing visible**: tested, the bars stayed. BB2 is required.

### BB2 – Slate widget fixed at 1920 (RVA 0x907F30, 15 bytes)
- Function at RVA 0x907F10 is a virtual `ComputeDesiredSize`-like getter (returns an FVector2D through `rdx`) of a Slate widget (allocated with `MakeShared`, 0x440 bytes, constructor at 0x396F50, vtable at RVA 0x2326628, slot 41). It reads a pointer from `this+0x340`; if non-null it returns the FVector2D at `[ptr+8]`, else a default constant (0,0).
- FWS rule (BBFix2): if X == 1920.0f (`0x44F00000`), return the default instead. That's what stops the game area being kept at 16:9. It also explains why the autosave icon was already at the real screen corner before the fix (drawn outside that area).
- Signature: `74 0F F2 0F 10 41 08 F2 0F 11 03 48 83 C4 20 5B C3 F2 0F 10 05 ?? ?? ?? ?? F2 0F 11 03 48 83 C4 20 5B C3`, patch at +2.
- Original 15 bytes: `F2 0F 10 41 08 F2 0F 11 03 48 83 C4 20 5B C3`
  (`movsd xmm0,[rcx+8]; movsd [rbx],xmm0; add rsp,20h; pop rbx; ret`).
- New 15 bytes, in place, no code cave: `F2 0F 10 41 08 81 79 08 00 00 F0 44 75 09 90`
  (`movsd xmm0,[rcx+8]; cmp dword [rcx+8],44F00000h; jne +9 (shared epilogue at 0x907F47); nop`, then falls into the original default path at 0x907F3F).

### FOV – Hor+ multipliers (RVA 0x125F486, 72 bytes)
- In the unconstrained path, the original code picks `XAxisMultiplier` (xmm10) / `YAxisMultiplier` (xmm11) from `AspectRatioAxisConstraint` (MaintainX: X=1, Y=w/h; MaintainY: X=h/w, Y=1). Projection: `M00 = X / tan(halfFOV)`, `M11 = Y / tan(halfFOV)`. `eax` = view width, `ecx` = height, `rdi` = FMinimalViewInfo, `xmm2` = half FOV (live, don't touch), `xmm7` = 1.0.
- The 72 bytes 0x125F486..0x125F4CE (constraint selection + both branches, no outside jumps into it, `xmm0`/`xmm1` free, `eax`/`ecx` not used after) are replaced with:
  ```
  cvtsi2ss xmm0, eax            ; w
  cvtsi2ss xmm1, ecx            ; h
  divss    xmm0, xmm1           ; A = w/h
  movaps   xmm11, xmm0          ; Y = A (MaintainX behaviour)
  cmp      byte [rdi+30h], 1    ; orthographic?
  je       setX                 ; ortho: unchanged original behaviour
  minss    xmm11, [rip+K]       ; Y = min(A, 16/9)
  mulss    xmm11, [rip+S]       ; Y *= s (extra FOV)
  setX: movaps xmm10, xmm11
  divss    xmm10, xmm0          ; X = Y / A
  jmp      0x125F4CE
  ; K = 16/9 at +0x34, S at +0x38 (float), rest = CC padding
  ```
  `s = 1 / (1 + Extra/100)`; the script rewrites only the 4 bytes at +0x38 when the slider moves (`$FovScaleOff = 0x38`). The axis-constraint setting is ignored (FWS forces it too).
- Original 72 bytes (also the signature):
  `3B C1 7E 05 80 3A 02 74 26 80 3A 01 74 21 80 7F 30 01 74 1B 66 44 0F 6E D1 44 0F 28 DF 66 0F 6E C0 45 0F 5B D2 0F 5B C0 F3 44 0F 5E D0 EB 19 66 44 0F 6E D8 44 0F 28 D7 66 0F 6E C1 45 0F 5B DB 0F 5B C0 F3 44 0F 5E D8`
- New 72 bytes (with s = 1.0):
  `F3 0F 2A C0 F3 0F 2A C9 F3 0F 5E C1 44 0F 28 D8 80 7F 30 01 74 12 F3 44 0F 5D 1D 15 00 00 00 F3 44 0F 59 1D 10 00 00 00 45 0F 28 D3 F3 44 0F 5E D0 EB 15 CC 39 8E E3 3F 00 00 80 3F CC CC CC CC CC CC CC CC CC CC CC CC`
- Safety check in the script: `FOV address - (BB1 address - 3) == 0xCF`.

## How this was found and checked

1. Downloaded fixes (Nexus all-in-one pack, ThirteenAG/xan1242 GitHub release) were gone or flagged; the owner refused Flawless Widescreen.
2. Read the Flawless Widescreen Spyro plugin (`SpyroReignitedTrilogy.lua` from "Spyro_FWS_VertPlus.zip") without running anything: it gave the BBFix1/BBFix2/FOVFix signatures and logic.
3. Dumped the decrypted module from the running game (a read-only `-Dump` mode in an earlier version) and disassembled it with Capstone; all three signatures are unique.
4. Emulated the patched code with Unicorn on the real dumped bytes: at 3440x1440, X=0.7442 and Y=1.7778 (vertical identical to 16:9); at 2560x1440 and 1920x1080 identical to the original; 32:9 OK; ortho unchanged; +20 % extra scales both by 1/1.2. BB2: (1920,1080) → (0,0); other sizes unchanged.
5. Owner tested v2 (console) then v3 (window + auto): works.

## PowerShell 5.1 pitfalls already hit or avoided

- Variables are **case-insensitive**: `$Defs` and `$defs` are the same variable (renamed to `$AllDefs`); the local was renamed `$wantBytes` so it can't be confused with `$script:Want`.
- Functions unroll arrays when returning them: use `return ,$array`. A one-byte array comes back as a scalar byte, which still works with `[byte[]]` parameters and with `.Length`.
- WinForms event handlers must use `$script:` for any state they change.
- No PowerShell was available in the sandbox where this was written: the script was reviewed by hand, not run there. It runs fine on the owner's Windows (5.1).

## Known limitations / possible next steps

- **Menus** (title, pause) remain 16:9 UMG art; the sides show the 3D world or the menu background. The fix would be a `~mods/*_P.pak` editing the menu widgets' anchors/backgrounds (like the Nexus "Ultrawide Pack"); that's data, not code, but needs UE4 pak/uasset tooling and the right engine version.
- Video cutscenes are 16:9 (mp4, nothing to do).
- Tearing reported once: it's V-Sync/VRR, not the patches (they don't touch presentation). Advice: enable V-Sync or G-Sync/FreeSync.
- A game update would break the signatures: the script then modifies nothing and logs it.
- Not tested on Battle.net (different exe/DRM).
- Possible improvements: hotkeys for FOV, a "check for game version" message with RVAs, English/French UI toggle, packaging the C# helper as a separate readable `.cs`.
