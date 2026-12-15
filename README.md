# Neurocast Tools

**Neurocast Tools 0.1.14** is the December 15 limited-internal release for selected team members. The package requires REAPER 7.72+ and ReaImGui. Existing subscribers can update through **ReaPack → Synchronize packages**. [Team feed](https://raw.githubusercontent.com/Logutin/reaper-reapack-neurocast-tools/main/index.xml)

## Current release 0.1.14

Open **mvsep_tool.lua** from Main actions. MVSep v0.3.4 starts in **Free** on each launch. Use **Refresh balance and Free quota** to check your balance and the team's remaining requests. You can queue several Free selections. Keep the tool open while the files wait on your computer, upload in turn and finish processing.

Select **Paid** to run a separate job while Free requests wait. Review the estimated credits and click **Cancel** to leave without sending. [Russian Help in 0.1.14](https://github.com/Logutin/reaper-reapack-neurocast-tools/blob/2d57780367813143f70b2d93e97e697ec0761a74/Neurocast_Tools/manuals/2026-10-28_mvsep_tool_manual_ru.html) · [Verification and release record](docs/2026-12-15_package_0.1.14.md)

## Previous release 0.1.13

From Main actions, run the installed **mvsep_tool.lua**. Choose **Source track** in MVSep or select one track in REAPER and click **Use selected track as source**. **Send for processing** opens a review of that track and the time selection. **I confirm** starts rendering.

**Clear completed** removes confirmed cancellations. For jobs with results, the row can be cleared after **Add to project** succeeds and **Remove from server** is confirmed. Open **Help** in MVSep for the Russian instructions included in 0.1.13. [Russian manual shipped with 0.1.13](https://github.com/Logutin/reaper-reapack-neurocast-tools/blob/8217e168e70f7b6ad100536e5862d51fa298cada/Neurocast_Tools/manuals/2026-10-28_mvsep_tool_manual_ru.html) · [Release record](docs/2026-12-10_package_0.1.13.md)

## Previous release 0.1.12

Run **mvsep_tool.lua** from the Main action list. MVSEP v0.2.3 shows your personal MVSep balance above **Output format**. The owner verified the displayed production balance and Russian **Help** in the packaged Windows installation. The installed receipt and all 77 Windows files matched the frozen package, with 14 Main actions registered exactly once. See the [release record](docs/2026-12-04_package_0.1.12.md).

## Previous release 0.1.11

DOCX Import v0.1.2 added optional conversion of dialogue parentheses to square brackets. ElevenLabs v2.1.14 added local Account Voices favorites, a favorites-only filter and confirmed bulk removal. See the [December 1 release record](docs/2026-12-01_package_0.1.11.md).

## Previous release 0.1.10

ElevenLabs v2.1.12 adds regional IPA suggestions, selected-track previews,
contextual sentence preview and undoable slash-delimited item replacements.
The package includes safe TTS retry controls and six offline manuals, including
the four newly packaged Help integrations. Status prose now reflects production
backend 1.15 and the owner's Windows acceptance. Missing illustrations remain
deferred; no broader platform or pronunciation-accuracy claim is made.

- Source/manual pin: `fa51860c858df0c810d3d124899ec709c54216b3`.
- Frozen corrected payload: `91e233c5be1478d72659cf1789d08c1a27ab32e6`.
- 63 Lua files, 219 platform records, 77 Windows files and 14 Main actions.
- All nine historical public versions preserved; native components unchanged.

The owner-tested runtime is unchanged by the subsequent manual correction.
Final corrected-manual installation readback passed in the authorized
`C:\extra_Reapers\Reaper_Empty_01`: receipt 0.1.10, 77 exact files, 14 Main
actions, one public-feed repository, exact public cache and unchanged identity.
The owner reported the reinstalled version passed live. Release checks are complete.

## Previous release: 0.1.9

ElevenLabs v2.1.7 accepts broad STS selections: empty/MIDI items and tracks
without matching voices are skipped while eligible audio continues. The
Russian/English report shows skipped counts and reasons. The offline manual
now explains select-all, omissions and FAST/shortcut behavior. Its 31 existing
screenshots and anchors are preserved, with older screenshot dates identified.

The owner passed the source workflow and packaged Windows startup/STS
explanation/Help/normal-close checks on 2026-10-09. Independent readback
verified receipt 0.1.9, all 71 exact Windows files and 14 exactly-once Main
actions. The public feed promotes the unchanged accepted candidate and
preserves all eight prior public versions. No Computer Use or repeated paid
processing was performed. The owner completed the disposable's switch to
the public feed. Final URL/cache, installed-file/action and settings readback
passed on 2026-10-09; the limited-internal release routine is complete.

Runtime source: 1f5ca2a87e0fc36e5cd621f1c86934fa85fd6a15.
Frozen distribution payload: ac23a1d76c45b297dd40b196ce50e2b320122389.
Two Lua files and the ElevenLabs HTML change; 59 other Lua files, DOCX HTML,
binaries, native extensions and notices retain their exact prior bytes.
The package retains 201 platform records and 14 Main actions per platform.

This is limited Windows package acceptance, not broad platform, network,
other-machine or full lifecycle qualification. Full manual content/layout
acceptance, existing MVSEP telemetry and Script Aligner retry limitations
remain separate. Script/toolset identities remain independent of ReaPack.

See the [0.1.9 release record](docs/2026-10-09_package_implementation_0.1.9.md),
[payload manifest](release-manifest.yml), and [source lock](release-source-lock.yml).
The [0.1.8 record](docs/2026-10-07_package_implementation_0.1.8.md) preserves
the previous DOCX manual/Help release. Failed candidate 0.1.6 remains excluded.

## Ownership and package shape

Runtime source and source tests belong to
[Logutin/auphonic-mt](https://github.com/Logutin/auphonic-mt).
Native source/build evidence belongs to
[Logutin/reaper_cyr_essentials](https://github.com/Logutin/reaper_cyr_essentials).
This repository owns selected payload copies, metadata, source lock, and the
generated index. Frozen direct-era sources are not package inputs.

One metapackage targets Windows x64, macOS x86_64, and macOS ARM64. Platform
metadata does not imply live qualification. Tests, qualification helpers,
credentials, telemetry identities, caches, and logs are excluded from delivery.

Historical evidence:
[release plan](docs/release_plan_neurocast_backend.md),
[0.1.1 Windows qualification](docs/2026-08-31_windows_local_qualification_0.1.1.md),
[0.1.2 update/UI smoke](docs/2026-09-02_windows_local_qualification_0.1.2.md),
[0.1.3 release record](docs/2026-09-03_package_implementation_0.1.3.md).
