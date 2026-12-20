# Buddy Pilot

Run **Play Buddy Pilot.cmd** from the project folder with the Godot editor build installed. Clear an Act with another Act ahead to see a draft. The opening hand reserves one choice for a new Buddy that can help next Act when one is available. The **PILOT** label identifies new entries. Later drafts and rerolls use the full eligible pool.

The launcher limits the run to **Boards 1–30** and sets a separate user directory under `%LOCALAPPDATA%\Sonic Spinball Runners\Buddy Pilot`. Settings, records, telemetry and Compendium progress stay there. Returning to the normal launcher restores the standard 52-entry roster and its usual profile. Exported games cannot activate the pilot.

## Collection and drafts

The pilot has 100 distinct Rumble Party identities. The original 52 retain their IDs. The 48 additions have their own discoveries, portraits and upgrade levels. A draft pick records a discovery, including one-shots. The longer-term target is 151. Further additions depend on how much variety these 100 bring to runs.

| Gameplay rarity | Collectible entries | Relative draft weight |
| --- | ---: | ---: |
| Common | 40 | 50 |
| Rare | 32 | 30 |
| Epic | 20 | 16 |
| Legendary | 8 | 4 |

An empty tier gets no weight. The game rolls a tier first, then a Buddy within it. Related alternatives with at least one new ID cannot share a hand or build. Existing legal pairs and upgrades remain available. Opposite directions of a chain can work together. Effects use gameplay events, and fixed score rates apply to the normal award. Extra points and virtual Rings never cause another physical pickup.

Three original Buddies have no eligible targets on the numbered Boards. The pilot uses these rules from the [decision audit](BUDDY_DECISIONS.md).

| Buddy | Pilot rule |
| --- | --- |
| Cheese | A bumper primes one physical Ring for 30 or 60 points. Chocola can prime the return trip. |
| Cubot | Every fourth accepted combo builder in an Act pays 80 points. Ring Links and valid refreshes at the cap count. |
| Picky | Every eight distinct physical pickups add 2% to all scoring, capped at 6%. The same pickup counts once per Act even across retries. |

The pilot reads the 48 [proposed effects and family groups](buddy_100_candidates.json) only when enabled. The [adapter](../scripts/prototype/buddy_pilot.gd) substitutes Holiday Omochao for Christmas Yeti, whose portrait is missing from the supplied archive. Both have Rare source rarity. Holiday Omochao uses the planned Common combo-tier effect. No crossover additions are included.

## Local portraits

The new PNGs stay local. On a fresh checkout, use your own copy of the supplied archive. The importer checks all 48 names and hashes against the [portrait manifest](../assets/ui/buddies/pilot/sources.json) before extracting missing files. It refuses to overwrite different images. No downloads or image conversion are needed.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\import_buddy_pilot.ps1 -Archive "D:\path\to\Sonic Rumble Party Buddy Portraits.zip"
```

## Verification

Run the headless regression from the repository root in an isolated profile.

```powershell
$profileRoot = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $profileRoot | Out-Null
$previous = $env:APPDATA, $env:LOCALAPPDATA, $env:SSR_BUDDY_PILOT
try {
    $env:APPDATA = $env:LOCALAPPDATA = $env:SSR_BUDDY_PILOT = $profileRoot
    & 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/buddy_pilot_regression.gd
} finally {
    $env:APPDATA, $env:LOCALAPPDATA, $env:SSR_BUDDY_PILOT = $previous
}
```

The test checks actual Board data, seeded hands, discoveries, ranks, conflicts, artwork and reward limits. It uses synthetic events. All 100 IDs can appear across different builds. Challenge-only effects, runner requirements and prerequisites still apply. The test does not measure typical unlock time, gameplay feel or long-run balance.
