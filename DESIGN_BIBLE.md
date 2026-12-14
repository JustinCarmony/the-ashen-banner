# THE ASHEN BANNER — DESIGN BIBLE

> *"A banner stitched from ash does not ask who burned the house. It asks who will rebuild the hearth."*
> — Strategist Elena Maris, upon raising the Ashen Banner over Fortress Alabaster

---

## 1. Vision, Tone & Design Pillars

**The Ashen Banner** is an original 108-Star political fantasy RPG built in **Godot 4.7**, inspired by the emotional intimacy, grand wartime sweep, and living headquarters fantasy of *Suikoden II* — verified by data-driven playtime telemetry at **17.5h Critical Path · 25.0h Standard Thorough · 41.4h 100% Completionist**.

At its heart, the game is a story about **two sworn brothers caught on opposite sides of a generational wound**. It refuses cardboard villains in favor of grounded political tragedy: tariffs, famine memory, fractured senates, weary soldiers, and the terrible seduction of absolute order. Yet against the cruelty of war, it insists on warmth—shared meals at a castle cook-off, a quiet dice game before a siege, a hundred ordinary artisans and exiles choosing to stand together under one roof.

### Five Core Pillars
1. **Intimate Tragedy Inside Geopolitical War**: Every treaty, skirmish, and siege carries human cost. The war between the Free League of Orenthia and the Vaelorian Hegemony is rooted in history rather than caricature.
2. **108 Living Stars of Destiny**: Every recruited ally has a constellation, a personal recruitment story, a place in Fortress Alabaster, a role in either 6-hero combat, war-room command, or castle life, and an individualized post-war epilogue.
3. **Three Interlocking Battle Scales**:
   - **6-Hero Tactical Turn-Based Combat** (front/back row formation, `S`/`M`/`L` weapon ranges, **45 Runes** with **79 Spells** and **78 Passive Effects**, **60 Unite Attacks**, plus the climactic Act III **3-Party / 18-Hero Night Raid Boss**).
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

| ID | Name | Canonical Title & Fighting Style | Core Arc |
|---|---|---|---|
| `kaelen` | **Kaelen Vance** | *Bearer of the Hearth-Ember* — Vanguard / Ashwood Twin Tonfas (`S`) / Seal of Ember | Adopted son of the late Greenhollow militia captain and reluctant commander of the Ashen Banner. Learns that leadership is bearing others' grief without hardening into stone. |
| `elena` | **Elena Maris** | *Architect of the Silver River* — Chief Strategist / Brass-Ferruled Compass-Headed Cane (`M`) | Former youngest tactical lecturer at the Orenthian Senate War College until Lord Corvus expelled her for exposing supply embezzlement. Matches wits with Soren across eight campaigns. |
| `liora` | **Liora Vance** | *Spear of Greenhollow* — Adoptive Sister & Quartermaster / Willow-Shaft Halberd (`M`) | Fierce, warmhearted anchor of Kaelen and Soren's childhood who keeps Fortress Alabaster fed and whole. Her near-fatal wound in Act III (`ch15`) becomes the emotional fulcrum of the True 108-Star Ending. |
| `garrick` | **Garrick Thorne** | *The Iron-Scarred Lion* — Veteran Mercenary & Trainer / Ashen Cleaver Greatsword (`S`) | Broad-shouldered mercenary captain who served beside Kaelen's foster father twenty years ago and refused Lord Corvus's gold; drills farmboys into disciplined soldiers without losing his gallows humor. |
| `talia` | **Talia Wren** | *Feather of the Whispering Pines* — Border Tracker & Scout Master / Cedar-Horn Longbow (`L`) | Forester and border tracker raised in the tall pines near Cedarvale who can read a regiment's strength from hoofprints in wet clay; bonds deeply with Garrick and Fenris. |
| `brennan` | **Brennan Oakhart** | *Shield of the Millbridge* — Vanguard & Fortress Guard / Oakbound Warmaul (`S`) | Gentle giant of a millwright's son from Greenhollow who enlisted in the Red Lantern brigade to spare his younger brothers; faces Kaelen in `duel_02` before pledging his strength to Fortress Alabaster. |
| `mireille` | **Mireille Halstead** | *Silver-Willow Apothecary* — Field Apothecary & Healer / Apothecary's Willow Censer (`L`) | Older sister to Soren Halstead and trained field apothecary of Highspire Abbey's river infirmary; tends wounded on both sides of the Silver-Weir and joins Kaelen to pull her brother back from the abyss. |
| `torin` | **Torin Ironbrow** | *Master of the Ember Anvil* — Master Blacksmith / Cinderpeak Sledge (`S`) | Stubborn master bladesmith exiled from Cinderpeak's guild hall after refusing to forge siege rams for Prince Malakor's slave-miners; sharpens all 108 Stars' weapons up to Level 16. |
| `seraphina` | **Seraphina Dusk** | *Keeper of the Fractured Seals* — Runologist & Rune Master / Codex of Quiet Stars (`L`) | Enigmatic runologist who spent a decade excavating the Sunken Reliquary; attaches and inscribes Runes for the entire army while studying whether the Shattered Covenant can ever be mended. |
| `vesper` | **Vesper Vane** | *Captain of the Silver-Weir* — River-Boat Captain & Ferryman / Tidebreaker Cutlass (`S`) | Dashing river-boat captain who ran blockades between Sunhaven and Corsair Cove; owes his life to Kaelen's father and ferries the Liberation Army across the Silver-Weir River. |
| `cedric` | **Cedric Hale** | *Warden of the East Pike* — Border Garrison Lancer / Riverguard Partisan (`M`) | Former junior sergeant of the Orenthian border garrison who disobeyed orders to burn a neutral village; formal, meticulous, and devoted to writing letters home to his mother in Sunhaven every Sunday. |
| `nyx` | **Nyx Veil** | *The Whispering Magnifier* — Private Investigator & Detective / Twin Stiletto Pens (`M`) | Unflappable private investigator from Orenthia's canal quarter who tracks missing persons, forged treaties, and rumors of unrecruited Stars from Fortress Alabaster's Detective Desk. |
| `rowan` | **Rowan Emberkettle** | *Sovereign of the Hearth-Pan* — Master Chef / Cast-Iron Cleaver (`S`) | Boisterous travelling chef who believes wars are won by hot broth as much as steel; transforms Fortress Alabaster's mess hall into a legendary culinary showdown arena. |
| `dante` | **Dante Sterling** | *The Six-Sided Gentleman* — Gambler & Dice Master / Ivory-Hilt Throwing Knives (`L`) | Silk-vested former Orenthian banker who lost his title exposing crooked war-bond speculators and runs Fortress Alabaster's lively Crown-Dice tavern parlor. |
| `isolde` | **Isolde Frost** | *Glacier-Axe Valkyrie* — Frostwatch Shieldmaiden / Rimefang Bearded Axe (`S`) | Tall shieldmaiden of the Frostwatch Highland clans sent south to verify whether Orenthia's rebellion had backbone enough to stand against Vaelor; blunt, honorable, and fiercely protective of the weak. |
| `orion` | **Orion Blink** | *The Absentminded Wayfarer* — Space-Folding Mage & Teleporter / Star-Mirror Rod (`L`) | Chronically lost space-folding mage whose Blinking Mirror grants the Liberation Army instant fast-travel across Orenthia and Vaelor. |
| `fenris` | **Fenris Ashenpaw** | *Silverfang of Wolf Ridge* — Highland Wolf-Kin Tracker / Ashen Knuckle-Claws (`S`) | Proud, swift-footed wolf-kin tracker of the Highland Silverfang pack whose mountain village was raided by Prince Malakor's outriders; bonds with Talia and silently guards Fortress Alabaster's gardens by moonlight. |
| `aeliana` | **Aeliana Voss** | *Crimson Dragoon of the Senate* — Former Senate Guard Lancer / Voss-Crest Glaive (`M`) | Eldest daughter of House Voss, stripped of her Senate guard commission after publicly accusing Lord Corvus of selling Orenthian border forts to Vaelor; drills Fortress Alabaster's lancers alongside Garrick. |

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
- **Fair Recruitment Design**: **81 Stars** are directly playable in 6-hero combat (with **82** bespoke `64×64` battle hero sprites including Soren); non-combat Stars enrich Fortress Alabaster services, unlock passive war-battle buffs, run minigames, and appear in army brigades. Every Star is organically discoverable via towns, dungeons, castle upgrades, or side-quests, with **no hidden unfair lockouts** before the clearly telegraphed Point of No Return (`ch16_eve_of_ironcrown`).
- **The Stone Tablet of Embers**: Stands in `fortress_great_hall`, inscribed automatically as each Star joins—giving players a clear constellation tracker, recruitment hints (via Detective Nyx Veil's investigation desk), and an unforgettable credits roll-call.

---

## 7. Core Mechanical Pillars

### 1. 6-Hero Turn-Based Combat & 18-Hero Night Raid
- **Formation & Weapon Ranges**: 3 Front Row + 3 Back Row slots. `S` (Short) attacks from front to enemy front; `M` (Medium) reaches across rows; `L` (Long) strikes any target from either row.
- **Runes & Unite Attacks**: Characters equip elemental, martial, support, and True Seal Runes (**45 total**, carrying **79 Spells** and **78 Passive Effects**) with 4-tier spell slot charges, alongside **60** signature multi-character **Unite Attacks** expressing character bonds (e.g., *Twin Willow Strike*, *Silver-Weir Broadside*, *Iron & Ember*).
- **3-Party Raid Boss (`ch11_night_raid_vanguard`)**: Players assemble 3 distinct 6-hero squads (18 Stars) to break Prince Malakor's Iron Vanguard across three synchronized battle phases—giving bench favorites their shining moment.

### 2. 1v1 Psychological Duels (7 Iconic Encounters)
- Rock-Paper-Scissors with heart: **Attack** beats **Wild Attack** (counter), **Wild Attack** breaks **Defend**, **Defend** absorbs **Attack** and builds counter-resolve.
- Every opponent broadcasts subtle character-driven **dialogue tells** before each round, rewarding attentive reading.
- Special scripted dramatic climax in `duel_07`: defending 3 consecutive turns triggers the True Ending's curse-shattering miracle.

### 3. Tactical Army War Battles (8 Campaigns)
- Turn-based grid warfare (minimum 8×6 to 12×8 tactical maps) featuring terrain bonuses, Infantry/Cavalry/Archer/Rune-Corps/Navy units led by recruited Stars, and special Strategist Commands issued by Elena Maris.
- Victories push the front line northward across the continent; losses trigger dramatic retreats or narrative setbacks without soft-locking progression.

### 4. Fortress Alabaster (4-Tier Castle Progression)
- **Tier 1 (`ch04`)**: Ruined keep reclaimed — Inn, Storage Vault, War Council Room & War Sand-Table Replay Archive, Stone Tablet of Embers, Blacksmith (Lv 1–6), and Dynamic Dawn / Noon / Dusk lighting (`[V]`).
- **Tier 2 (`ch06`)**: Market Wing opens — Item/Armor/Rune Shops, Appraisal Desk, **Fortress Workshop & Synthesis** (18 recipes), **Expedition Dispatches** (12 regional missions), Tavern with **Chinchirorin Crown-Dice** & **Banner & Crown** 3×3 Tabletop Card Game (24 cards / 6 rivals), Blacksmith (Lv 7–10).
- **Tier 3 (`ch09`)**: Docks & Garden bloom — River Ferry Network, **Iron Skillet Culinary Cook-Off Arena** (6 rivals / 30 recipes, `bgm_cooking_showdown`), Bathhouse, Orchard & **Silver-Weir Fishing Pier** (16 species across 4 docks), **Fortress Bounty Board** (12 hunts D→SS), Suggestion Box (48 letters), Blacksmith (Lv 11–13).
- **Tier 4 (`ch12`)**: The White Bastion — Full festival plaza, Teleport Mirror fast-travel, **7-Tab Grand Library & Music Hall** (CG Gallery, Bestiary, 12 World Codex Scrolls, 12 Collectible Old Books Vol. I–XII, 108 Companion Bonds, 40-Track Music Hall, **Hall of Embers** 24 Medals), **Fortress Alabaster Theater** (4 castable plays / 32 beats / 128 Star-personality lines), **4-Tier Arena Boss Rush Gauntlet**, **Clara Meridian's 7-Region Political Atlas & Trade Arbitrage**, Master Forge (Lv 14–16 + 5 Elemental Tempers), and Detective Nyx Veil's Silhouette Caseboard.

---

## 8. Audio-Visual Direction & Verified Playtime Telemetry

- **Visual Identity**: Late-90s PS1 painterly watercolor & crisp ink aesthetic rendered natively at `1280×720` (and verified multi-resolution up to `1920×1080`) with pixel-crisp UI overlays, **113 painted bust portraits** (108 Stars + 5 Antagonists), **15 painted battle backdrops** (`bg_*`), **12 canon-locked 16:9 story CGs** (`cg_*`), **10 Studio Architectural Biome Tilesets** (`512×512`), **108 overworld sprites**, **82 battle hero sprites**, **78 enemy/boss sprites**, and **36 bespoke 32-bit UI sprites** (8 facility emblems, 8 elemental seals, 8 combat status badges, 6 war units, 3 star icons, cursor, frame & app icon).
- **Musical & Foley Identity**: **95/95 studio-mastered audio assets** — **40 seamless orchestral BGM tracks** (`bgm_title` through `bgm_epilogue_108`, `28.8s–37.9s`, `max_loop_seam=0.0176`) shifting dynamically from pastoral flutes and port accordions to tense war drums, cathedral choirs, and the tragic willow motif shared by Kaelen, Liora, and Soren, paired with **55 physical-modeling Foley SFX** (`max_peak=0.9290`, verified in-context by `harness/audit_audio_mix.py`).
- **Authored Content & Live-Verified Playtime Telemetry** (`harness/playtest_telemetry.py`):
  - **164,593 grand total authored words**: **151,086** dialogue words across **345/345 wired scenes** (`4,109` lines, `557` choices: `37` main story, `108` recruitments, `108` companion bonds, `92` castle & world banters) plus **13,507** lore words (`12` Old Books `3,826`w, `12` World Codex Scrolls `4,005`w, `48` Suggestion Box Letters `5,676`w).
  - **Critical Path (`17.45h` / ~66.4k words read)**: `6.15h` narrative & cutscenes · `2.46h` exploration, puzzles & plaques · `6.10h` combat, bosses, raid, duels & wars · `2.74h` Fortress Alabaster pillars.
  - **Standard Thorough (`24.95h` / ~92.7k words read)**: `8.58h` narrative & cutscenes · `3.50h` exploration, puzzles & plaques · `7.31h` combat, bosses, raid, duels & wars · `5.56h` Fortress Alabaster pillars.
  - **100% Completionist (`41.41h` / 164.6k words read)**: `15.24h` narrative & cutscenes (`13.99h` full script at 180 WPM) · `4.91h` exploration, 11 dungeon rune puzzles & 14 plaques · `9.10h` combat, 20 major bosses, 18-hero Night Raid, 7 duels & 8 army wars · `12.15h` Fortress Alabaster & 16-Pillar Mastery.
  - **Simulated Campaign Curve**: `160` battles including `20` major bosses, ending at Party Level **`59`** with balanced **`1.17×`** core Potch surplus (`1,034,105` earned) and **`1.31×`** completionist Potch surplus (`1,235,663` earned vs. `941,950` sinks).
