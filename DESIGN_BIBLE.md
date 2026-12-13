# THE ASHEN BANNER — DESIGN BIBLE

> *"A banner stitched from ash does not ask who burned the house. It asks who will rebuild the hearth."*
> — Strategist Elena Maris, upon raising the Ashen Banner over Fortress Alabaster

---

## 1. Vision, Tone & Design Pillars

**The Ashen Banner** is an original 20-hour, 108-Star political fantasy RPG built in Godot 4, inspired by the emotional intimacy, grand wartime sweep, and living headquarters fantasy of *Suikoden II*.

At its heart, the game is a story about **two sworn brothers caught on opposite sides of a generational wound**. It refuses cardboard villains in favor of grounded political tragedy: tariffs, famine memory, fractured senates, weary soldiers, and the terrible seduction of absolute order. Yet against the cruelty of war, it insists on warmth—shared meals at a castle cook-off, a quiet dice game before a siege, a hundred ordinary artisans and exiles choosing to stand together under one roof.

### Five Core Pillars
1. **Intimate Tragedy Inside Geopolitical War**: Every treaty, skirmish, and siege carries human cost. The war between the Free League of Orenthia and the Vaelorian Hegemony is rooted in history rather than caricature.
2. **108 Living Stars of Destiny**: Every recruited ally has a constellation, a personal recruitment story, a place in Fortress Alabaster, a role in either 6-hero combat, war-room command, or castle life, and an individualized post-war epilogue.
3. **Three Interlocking Battle Scales**:
   - **6-Hero Tactical Turn-Based Combat** (front/back row formation, `S`/`M`/`L` weapon ranges, 35+ Runes, 24+ Unite Attacks, plus the climactic Act III **3-Party / 18-Hero Night Raid Boss**).
   - **1v1 Psychological Duels** (7 scripted duels built on Attack / Defend / Wild Attack tells and dramatic dialogue exchanges).
   - **Tactical Army War Battles** (8 grid-based strategic campaigns pitting Star-led battalions against Vaelorian legions).
4. **Fortress Alabaster — A Living 4-Tier Castle HQ**: A ruined river-island stronghold that transforms across four distinct architectural and civic tiers as Stars join—blossoming with markets, docks, gardens, blacksmiths, rune ateliers, tavern dice, culinary showdowns, and the Stone Tablet of Embers.
5. **Earned Hope**: The True 108-Star Ending (*"Under the Willow Tree"*) is not a passive checklist reward; it requires both uniting all 108 Stars before the Point of No Return (`ch16_eve_of_ironcrown`) **and** proving Kaelen's mercy in the final 1v1 duel (`duel_07`) by choosing **Defend** for three consecutive turns to shatter the Twin Seals' curse rather than slay his sworn brother.

---

## 2. World Lore & History

### The Silver-Weir Basin
The continent's heart is carved by the **Silver-Weir River**, a broad glacial artery flowing southward from the Iron Marches to the sunlit Sea of Sunhaven. Control of the Silver-Weir means control of grain, iron ore, and river barges—the lifeblood of two rival civilizations.

### The Two Nations

#### The Free League of Orenthia (South & Riverlands)
A proud confederation of six merchant city-states, river guilds, mountain abbeys, and highland clans governed by the **Orenthia Senate**. Orenthia treasures civic autonomy, maritime trade, and pluralistic culture—from the bustling quays of **Sunhaven Port** to the cloisters of **Highspire Abbey** and the dwarven forges of **Brassgate Citadel**.

Its greatest weakness is mercantile myopia. Thirty winters before the game begins, during the **Great Winter Famine**, frost destroyed the northern Vaelorian harvests. When northern envoys begged Orenthia for emergency river grain, the Senate—fearing price spikes and debt defaults—closed the Emerald Bridge river locks and let tens of thousands starve. Orenthia's younger generation barely remembers the famine; Vaelor never forgot.

#### The Vaelorian Hegemony (Northern Iron Marches)
Forged from the survivors of the Great Winter Famine, Vaelor replaced fractured baronies with a stern **imperial meritocracy** organized around logistics, conscription roads, and iron discipline. Commoners can rise to generalship through service, and granaries are state-guarded against winter.

Yet Vaelor's strength has curdled into revanchist bitterness. Under aging **Emperor Aldric**, the war faction—spearheaded by his cruel heir **Prince Malakor**—believes Orenthia will only respect steel. Honorable old-guard commanders like **General Cassian Falk** serve out of duty to Vaelor's common folk, quietly dreading the monster Malakor is becoming.

### The Twin Ancient Covenants
Long before Orenthia or Vaelor existed, the valley was bound by a single mythic compact of hearth and law. In a forgotten age of hubris, that compact fractured into **Twin Ancient Covenants**—two True Seals bound to mortal bloodlines:

- **The Seal of Ember** *(Kaelen Vance)*: The covenant of bonds, shared memory, hearthfire, healing, and willing sacrifice. Its power grows not from dominance, but from the trust of chosen companions—resonating most brightly when all 108 Stars stand united.
- **The Seal of Crown** *(Soren Halstead)*: The covenant of command, iron order, strategic clarity, and dominion. It grants the strength to bend empires and crush chaos, yet gradually numbs empathy and isolates its bearer behind cold necessity.

#### The Curse of Collision & The Shattered Covenant
Separated, the two Seals are incomplete—and haunted by **The Shattered Covenant** (`covenant_shade`), an ancient celestial war-spirit born from their sundered half-truths. In every generation that the Twin Seals awaken, the Shattered Covenant subtly inflames grief and war so that one bearer will kill the other and merge the Seals in blood. Only when the Seal of Ember carries the full light of 108 willing Stars *and* refuses the final killing blow can the curse be broken instead of fulfilled.

---

## 3. Geography & The 34 World Maps

The playable world spans **34 interconnected maps** across eight regional zones, all anchored around `world_overworld` and reachable from the prologue's `red_lantern_camp`:

| Region | Maps | Narrative & Mechanical Role |
|---|---|---|
| **Overworld** | `world_overworld` | Painted strategic travel map connecting every unlocked hub across Orenthia and Vaelor. |
| **Greenhollow Borderlands** | `red_lantern_camp`, `willow_shrine`, `greenhollow_village`, `border_watch_road`, `sunken_reliquary` | Act 0–I opening arc: the false-flag massacre, the childhood shrine pact, Garrick & Liora's refuge, and the Twin Seals' awakening. |
| **Sunhaven Coast** | `sunhaven_port`, `sunhaven_docks`, `silverweir_ferry_crossing`, `corsair_cove`, `sunken_aqueduct` | Vibrant southern trade hub, river corsairs, first tactical war battle (`war_01`), and the site of Soren's fateful separation. |
| **Fortress Alabaster (HQ)** | `fortress_courtyard`, `fortress_great_hall`, `fortress_market_wing`, `fortress_docks_garden` | The 4-tier evolving island castle: War Council, Stone Tablet of Embers, Blacksmith, Rune Atelier, Tavern Dice, Cooking Arena, Ferry & Blink Fast-Travel. |
| **Orenthian Heartland** | `cedarvale_town`, `whispering_woods`, `orenthia_senate_city`, `senate_undercroft`, `emerald_bridge` | Political core of the Free League, Lord Corvus's conspiracy, Malakor's Act III invasion, and key river bridges. |
| **Mirefen Wetlands** | `mirefen_outpost`, `mist_marsh_ruins` | Fog-bound southeastern marshes guarding Orenthia's river flank; site of `war_03` and Castle Tier 2 growth. |
| **Highspire Highlands** | `highspire_abbey`, `plague_catacombs` | Cloud-piercing monastic refuge targeted by Malakor's alchemical blight; site of `duel_03`. |
| **Brassgate Forge-Marches** | `brassgate_citadel`, `cinderpeak_mines`, `ember_foundry_depths` | Mountain fortress and subterranean dwarven forges supplying the Ashen Banner's siege arms; site of `war_04`. |
| **Vaelorian North** | `iron_pass_fort`, `frostwatch_village`, `wolf_ridge_trail`, `glacier_sanctum`, `ironcrown_outskirts`, `ironcrown_palace`, `vault_of_covenants` | Act III–IV northern campaign: crossing into Vaelor, confronting the human cost of the Great Winter Famine, uncovering the Covenant truth, and besieging Ironcrown. |

---

## 4. Core Cast & Antagonists

### The 18 Core Stars of Destiny
These 18 heroes anchor the main storyline, war council, and major Unite Attacks (joining across Acts 0–II alongside 90 additional recruitable Stars to complete the 108):

| ID | Name | Role & Fighting Style | Core Arc |
|---|---|---|---|
| `kaelen` | **Kaelen Vance** | Protagonist / Twin Tonfas (`S`) / Seal of Ember | Adopted orphan of Greenhollow and reluctant commander of the Ashen Banner. Learns that leadership is bearing others' grief without hardening into stone. |
| `elena` | **Elena Maris** | Chief Strategist / Tactician Fan (`M`) | Disgraced former Orenthian naval scholar whose brilliant river tactics turn a refugee band into an army. Matches wits with Soren across eight campaigns. |
| `liora` | **Liora Vance** | Adoptive Sister / Quarterstaff & Martial Arts (`S`) | Fierce, warmhearted anchor of Kaelen and Soren's childhood. Her near-fatal wound in Act III (`ch15`) becomes the emotional fulcrum of the True 108-Star Ending. |
| `garrick` | **Garrick Stone** | Veteran Mercenary / Greatsword (`S`) | Gruff frontier sellsword who pulls Kaelen from the river after Red Lantern Gorge and becomes his stalwart older-brother mentor. |
| `talia` | **Talia Reid** | Border Sharpshooter / Longbow (`L`) | Keen-eyed Greenhollow hunter and Garrick's longtime partner; distrusts nobles until Kaelen earns her loyalty. |
| `brennan` | **Captain Brennan Holt** | Corsair Admiral / Cutlass & Pistol (`M`) | Swaggering captain of Corsair Cove who challenges Kaelen in `duel_02` before pledging the Silver-Weir river fleet to Fortress Alabaster. |
| `mireille` | **Mireille Laurent** | Quartermaster & Diplomat / Rapier (`S`) | Sunhaven merchant-guild dissident who turns Fortress Alabaster's logistics, trade wings, and supply lines into a thriving sanctuary. |
| `torin` | **Torin Ironhand** | Master Blacksmith / War Hammer (`S`) | Dwarven-trained forge-master from Cinderpeak who sharpens the army's weapons up to Level 16 and anchors Brassgate's alliance. |
| `seraphina` | **Seraphina Vale** | Paladin Captain / Halberd (`M`) | Principled officer of the Orenthian Civic Guard who defects from Lord Corvus's corrupt Senate to uphold the League's true oath. |
| `vesper` | **Vesper Locke** | Spymaster & Courier / Twin Daggers (`S`) | Charming information broker of Sunhaven who runs intelligence networks, unlocks secret paths, and exposes Corvus's ledgers. |
| `cedric` | **Cedric Thorne** | Archivist & Battlemage / Rune Staff (`L`) | Dry-witted scholar of ancient covenants who tends the Stone Tablet of Embers and deciphers the history of the Twin Seals. |
| `nyx` | **Nyx Ashveil** | Marsh Ranger / Throwing Knives (`L`) | Quiet Mirefen tracker who survived an early Vaelorian border raid and guides the army through the mist-bound wetlands. |
| `rowan` | **Rowan Alder** | Warden of Whispering Woods / Spear (`M`) | Protector of Cedarvale's ancient groves; defends refugees fleeing Malakor's scorched-earth campaign. |
| `dante` | **Dante Crest** | Duelist & Fencing Master / Estoc (`S`) | Aristocratic Orenthian swordmaster disillusioned by Senate cowardice; trains Kaelen in reading duel tells. |
| `isolde` | **Isolde Morn** | Highspire Abbess-Healer / Censer Rod (`L`) | Compassionate physician-priestess who fights the alchemical blight in Highspire Abbey and oversees Fortress Alabaster's infirmary. |
| `orion` | **Orion Starweaver** | Astronomer-Seer / Astrolabe Orb (`L`) | Blind-in-one-eye stargazer who reads the 108 Constellations and guides the party to the Glacier Sanctum. |
| `fenris` | **Fenris Stormbrow** | Highland Berserker / Twin Axes (`S`) | Boisterous clan champion of the northern foothills; his loyalty secures Brassgate and opens the road to Frostwatch. |
| `aeliana` | **Aeliana Frost** | Exiled Vaelorian Rune-Scholar / Crystal Blade (`M`) | Former imperial archivist who fled Malakor's purges; bridges Orenthian and Vaelorian hearts and unlocks the lore of the Vault of Covenants. |

### The Five Key Antagonists
- **Soren Halstead (`soren`)** — *The Reluctant Sovereign*: Kaelen's sworn brother and bearer of the Seal of Crown. Haunted by the Red Lantern massacre and Vaelor's famine history, Soren concludes that weak democracies and sadistic princes will bleed both nations dry forever. He infiltrates Vaelor, topples Malakor's faction from within, and assumes the Iron Throne—willing to become a tyrant for one generation so no child ever leaps from a burning cliff again.
- **Prince Malakor (`malakor`)** — *The Iron Hound*: Sadistic Vaelorian crown prince who colludes with Lord Corvus to stage the Red Lantern false-flag slaughter. Even after Soren outmaneuvers him politically, Malakor turns his fanatic Iron Vanguard into a roving engine of terror, culminating in the Act III 18-hero Night Raid (`boss_malakor_vanguard`) and `duel_05`.
- **Lord Corvus (`corvus`)** — *The Velvet Viper*: Corrupt Orenthian Senator who profited from the Great Winter Famine and secretly sells out the Youth Border Brigade to secure wartime grain monopolies. Exposed in Act II and broken in Act III.
- **General Cassian Falk (`cassian`)** — *Shield of the North*: Weathered 52-year-old Vaelorian veteran who rose from starving peasant boy to Imperial General. Despises Malakor's cruelty, respects Soren's reforms, and faces Kaelen in an honorable duel at Wolf Ridge (`duel_06`) before helping spare Ironcrown's civilians.
- **The Shattered Covenant (`covenant_shade`)** — *The Hollow Law*: Ancient mythic war-spirit born from the sundered Twin Seals. Manifests in the Vault of Covenants (`ch18_vault_of_covenants`) as the final 6-hero RPG boss, seeking to force Kaelen and Soren to annihilate one another.

---

## 5. The 20-Chapter Story Architecture (Acts 0–4)

| Ch | ID | Act | Title | Key Set-Pieces & Milestones |
|---:|---|---:|---|---|
| 0 | `ch00_prologue` | 0 | Red Lanterns on the Gorge | False-flag massacre; `duel_01`; Cliff Leap (`cg_red_lantern_leap`). |
| 1 | `ch01_willow_pact` | 1 | Oath Beneath the Willow | Reunion at Willow Shrine; Garrick, Talia, Liora join; border dragoon ambush. |
| 2 | `ch02_sunken_seals` | 1 | The Sunken Reliquary | Twin Seals awaken (`cg_twin_seals`); Elena & Vesper join in Sunhaven. |
| 3 | `ch03_sunhaven_betrayal` | 1 | Tides of Silver-Weir | Aqueduct ambush; `duel_02` (Brennan); `war_01` (Ferry Crossing); Soren separates. |
| 4 | `ch04_the_ashen_banner` | 1 | Raising the Ashen Banner | Claim Fortress Alabaster (`cg_raising_banner`); **Castle Tier 1** unlocks. |
| 5 | `ch05_senate_of_vipers` | 2 | The Senate of Vipers | Senate Undercroft espionage; Soren revealed as Imperial Tactician; `war_02` (Emerald Bridge). |
| 6 | `ch06_mist_of_mirefen` | 2 | The Mist of Mirefen | Relieve Mirefen Outpost; `war_03` (Mirefen Shallows); **Castle Tier 2** unlocks. |
| 7 | `ch07_bell_of_highspire` | 2 | Bells of Highspire Abbey | Purge Plague Catacombs; `duel_03` (Highspire Cloister); Isolde & Orion join. |
| 8 | `ch08_iron_and_ember` | 2 | Forge of Brassgate | Ember Foundry crisis; `war_04` (Siege of Brassgate Pass — Elena vs. Soren). |
| 9 | `ch09_crown_of_blood` | 2 | The Crown of Blood | Soren's coup (`cg_soren_coronation`); `duel_04` (Brothers' Parley); **Castle Tier 3** unlocks. |
| 10 | `ch10_scourge_of_malakor` | 3 | The Red Harvest | Malakor's rogue rampage; `war_05` (Cedarvale Crossing); Corvus's reckoning. |
| 11 | `ch11_night_raid_vanguard` | 3 | Night of Eighteen Blades | **3-Party / 18-Hero Raid Boss** (`boss_malakor_vanguard`, `cg_night_raid_vanguard`) + `duel_05` vs. Malakor. |
| 12 | `ch12_white_bastion` | 3 | The White Bastion | **Castle Tier 4** (Full Fortress Alabaster); `war_06` (Storming Iron Pass Fort). |
| 13 | `ch13_frostwatch_oath` | 3 | Across the Frostwatch | Humanizing Vaelor at Frostwatch Village; `duel_06` vs. General Cassian Falk. |
| 14 | `ch14_glacier_sanctum` | 3 | The Glacier Sanctum | Truth of the Twin Seals & the Shattered Covenant revealed beneath the glacier. |
| 15 | `ch15_tragedy_at_iron_pass` | 3 | The Price of the Crown | `war_07` (Ironcrown Approaches); Liora takes the poisoned Seal-bolt to save Kaelen. |
| 16 | `ch16_eve_of_ironcrown` | 4 | Eve of Ironcrown | **POINT OF NO RETURN** — Final 108-Star lock, night-before-battle conversations. |
| 17 | `ch17_siege_of_ironcrown` | 4 | Siege of Ironcrown | `war_08` (Grand Siege of Ironcrown, `cg_siege_ironcrown`); storming Ironcrown Palace. |
| 18 | `ch18_vault_of_covenants` | 4 | The Shattered Covenant | Final 6-hero boss (`boss_covenant_shade`); Final 1v1 Duel (`duel_07`, `cg_final_duel`) at Willow Shrine. |
| 19 | `ch19_epilogue` | 4 | Stars of the Ashen Banner | Ending resolution (`ending_normal` / `ending_bad` / `ending_true_108`) + 108-Star Epilogue Roll Call. |

### The Three Endings
1. **True 108-Star Ending — `"Under the Willow Tree"` (`ending_true_108`)**
   - **Requirements**: All **108 Stars of Destiny** recruited prior to crossing `ch16_eve_of_ironcrown`, **AND** during `duel_07` against Soren beneath the Willow Tree, Kaelen selects **Defend** for **3 consecutive turns** without striking Soren.
   - **Outcome**: The united resonance of all 108 Stars channels through the Seal of Ember, shattering the Covenant's blood-curse rather than Soren's life. Soren breaks down and lets go of the Crown; the ember-light heals Liora's fatal wound. Months later, as Orenthia and Vaelor sign the Silver-Weir Grain & Peace Charter, Kaelen, Liora, and Soren sit together at dawn under the blooming willow tree (`cg_ending_true_108`, `bgm_true_ending`).
2. **Normal Ending — `"Ashes & Crowns"` (`ending_normal`)**
   - **Requirements**: Defeat `boss_covenant_shade` and win `duel_07` by defeating Soren in combat (or reach `ch18` without all 108 Stars).
   - **Outcome**: Peace is won at a heartbreaking price. Soren dies reconciled in Kaelen's arms beneath the willow tree, whispering that Kaelen proved kindness could outlast iron. Liora recovers only if 90+ Stars stood by her; otherwise her memory guides the rebuilding riverlands. Kaelen lays his tonfas beside the stone shrine at sunset (`cg_ending_normal`, `bgm_epilogue_108`).
3. **Bad Ending — `"The Empty Throne"` (`ending_bad`)**
   - **Requirements**: Lose `duel_07` to Soren, OR complete `ch18` having recruited fewer than 60 Stars while executing captured foes / embracing dominion dialogue choices.
   - **Outcome**: The Curse of Collision completes itself. One brother sits alone in rain-drenched Ironcrown Palace over an exhausted empire and a broken League, an empty crown resting on cold marble as grey ash drifts through shattered stained glass (`cg_ending_bad`, `bgm_tragedy`).

---

## 6. The 108 Stars of Destiny Philosophy

- **36 Heavenly Stars (Vanguard & Pillars)**: Major story companions, generals, strategists, and faction leaders who shape the campaign's spine.
- **72 Earthly Stars (The Living World)**: Cooks, blacksmiths, dice sharks, botanists, musicians, archivists, ferrymen, runaway imperial conscripts, eccentric inventors, and borderland farmers.
- **Fair Recruitment Design**: At least 60+ Stars are directly playable in 6-hero combat; non-combat Stars enrich Fortress Alabaster services, unlock passive war-battle buffs, run minigames, and appear in army brigades. Every Star is organically discoverable via towns, dungeons, castle upgrades, or side-quests, with **no hidden unfair lockouts** before the clearly telegraphed Point of No Return (`ch16_eve_of_ironcrown`).
- **The Stone Tablet of Embers**: Stands in `fortress_great_hall`, inscribed automatically as each Star joins—giving players a clear constellation tracker, recruitment hints (via Vesper Locke's spy desk), and an unforgettable credits roll-call.

---

## 7. Core Mechanical Pillars

### 1. 6-Hero Turn-Based Combat & 18-Hero Night Raid
- **Formation & Weapon Ranges**: 3 Front Row + 3 Back Row slots. `S` (Short) attacks from front to enemy front; `M` (Medium) reaches across rows; `L` (Long) strikes any target from either row.
- **Runes & Unite Attacks**: Characters equip elemental, martial, and utility Runes (35+ total) with 4-tier spell slot charges, alongside 24+ signature multi-character **Unite Attacks** expressing character bonds (e.g., *Twin Willow Strike*, *Silver-Weir Broadside*, *Iron & Ember*).
- **3-Party Raid Boss (`ch11_night_raid_vanguard`)**: Players assemble 3 distinct 6-hero squads (18 Stars) to break Prince Malakor's Iron Vanguard across three synchronized battle phases—giving bench favorites their shining moment.

### 2. 1v1 Psychological Duels (7 Iconic Encounters)
- Rock-Paper-Scissors with heart: **Attack** beats **Wild Attack** (counter), **Wild Attack** breaks **Defend**, **Defend** absorbs **Attack** and builds counter-resolve.
- Every opponent broadcasts subtle character-driven **dialogue tells** before each round, rewarding attentive reading.
- Special scripted dramatic climax in `duel_07`: defending 3 consecutive turns triggers the True Ending's curse-shattering miracle.

### 3. Tactical Army War Battles (8 Campaigns)
- Turn-based grid warfare (minimum 8×6 to 12×8 tactical maps) featuring terrain bonuses, Infantry/Cavalry/Archer/Rune-Corps/Navy units led by recruited Stars, and special Strategist Commands issued by Elena Maris.
- Victories push the front line northward across the continent; losses trigger dramatic retreats or narrative setbacks without soft-locking progression.

### 4. Fortress Alabaster (4-Tier Castle Progression)
- **Tier 1 (`ch04`)**: Ruined keep reclaimed — Inn, Storage Vault, War Council Room, Stone Tablet of Embers, Blacksmith (Lv 1–6).
- **Tier 2 (`ch06`)**: Market Wing opens — Item/Armor/Rune Shops, Appraisal Desk, Tavern & Chinchiro-style Dice Minigame, Blacksmith (Lv 7–10).
- **Tier 3 (`ch09`)**: Docks & Garden bloom — River Ferry Network, Culinary Cook-Off Arena (`bgm_cooking_showdown`), Bathhouse, Orchard & Fishing Pier, Blacksmith (Lv 11–13).
- **Tier 4 (`ch12`)**: The White Bastion — Full festival plaza, Teleport Mirror fast-travel, Grand Library & Music Hall, Master Forge (Lv 14–16), Spymaster Star-Hint Desk.

---

## 8. Audio-Visual Direction & 20-Hour Pacing

- **Visual Identity**: Late-90s PS1 painterly watercolor & crisp ink aesthetic rendered natively at `1280×720` with pixel-crisp UI overlays, 113 painted bust portraits (108 Stars + 5 Antagonists), 15 painted battle backdrops (`bg_*`), and 12 dramatic 16:9 story CGs (`cg_*`).
- **Musical Identity**: 34 bespoke BGM tracks (`bgm_title` through `bgm_epilogue_108`) shifting dynamically from pastoral flutes and port accordions to tense war drums, cathedral choirs, and the tragic willow motif shared by Kaelen, Liora, and Soren.
- **20-Hour Pacing Budget**:
  - Story & Character Dialogue (~35,000–45,000 words across main chapters, castle banter, and recruitment scenes): ~4.5h
  - World & Dungeon Exploration across 34 Maps: ~7.5h
  - Major Bosses, 18-Hero Night Raid, 8 Army Battles & 7 Scripted Duels: ~6.0h
  - 108-Star Side-Quests, Fortress Alabaster Minigames, Smithing & Party Optimization: ~2.0–3.5h
  - **Total Target**: **20–21.5 hours** of rich, brisk, zero-filler political RPG adventure.
