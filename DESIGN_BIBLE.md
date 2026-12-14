# THE ASHEN BANNER — DESIGN BIBLE

> *"A banner stitched from ash does not ask who burned the house. It asks who will rebuild the hearth."*
> — Strategist Elena Maris, upon raising the Ashen Banner over Fortress Alabaster

---

## 1. Vision, Tone & Design Pillars

**The Ashen Banner** is an original 108-Star political fantasy RPG built in **Godot 4.7.2**, inspired by the emotional intimacy, grand wartime sweep, and living headquarters fantasy of *Suikoden II* — verified by data-driven playtime telemetry at **17.49h Critical Path · 25.00h Standard Thorough · 41.45h 100% Completionist**.

At its heart, the game is a story about **two sworn brothers caught on opposite sides of a generational wound**. It refuses cardboard villains in favor of grounded political tragedy: tariffs, famine memory, fractured senates, weary soldiers, and the terrible seduction of absolute order. Yet against the cruelty of war, it insists on warmth—shared meals at a castle cook-off, a quiet dice game before a siege, a hundred ordinary artisans and exiles choosing to stand together under one roof.

### Five Core Pillars
1. **Intimate Tragedy Inside Geopolitical War**: Every treaty, skirmish, and siege carries human cost. The war between the Free League of Orenthia and the Vaelorian Hegemony is rooted in history rather than caricature.
2. **108 Living Stars of Destiny**: Every recruited ally has a constellation, a personal recruitment story, a place in Fortress Alabaster, a role in either 6-hero combat, war-room command, or castle life, and an individualized post-war epilogue.
3. **Three Interlocking Battle Scales**:
   - **6-Hero Tactical Turn-Based Combat** (front/back row formation, `S`/`M`/`L` weapon ranges, **45 Runes** across multi-slot **Head / R-Hand / L-Hand** sockets with **79 Spells** and **78 Passive Effects**, **60 Unite Attacks**, **78 enemy species** including **20 major bosses**, plus the climactic Act III **3-Party / 18-Hero Night Raid Boss**).
   - **1v1 Psychological Duels** (7 scripted duels built on Attack / Defend / Wild Attack tells and dramatic dialogue exchanges).
   - **Tactical Army War Battles** (8 grid-based strategic campaigns pitting Star-led battalions against Vaelorian legions).
4. **Fortress Alabaster — A Living 4-Tier Castle HQ**: A ruined river-island stronghold that transforms across four distinct architectural and civic tiers (*Crumbled Bastion → Rising Keep → Grand Citadel → Sovereign Fortress*) with live Tier Morale Bonuses as Stars join—blossoming with markets, docks, gardens, blacksmiths, multi-slot rune sanctuary, tavern dice & Banner & Crown cards, culinary showdowns, theater, bounties, and the Stone Tablet of Embers.
5. **Earned Hope**: The True 108-Star Ending (*"Under the Willow Tree"*) is not a passive checklist reward; it requires both uniting all 108 Stars before the Point of No Return (`ch16_eve_of_ironcrown`) **and** proving Kaelen's mercy in the final 1v1 duel (`duel_07`) by choosing **Defend** for three consecutive turns to shatter the Twin Seals' curse rather than slay his sworn brother.

---

## 2. World Lore & History

### The Silver-Weir Basin
The continent's heart is carved by the **Silver-Weir River**, a broad glacial artery flowing southward from the Iron Marches to the sunlit Sea of Sunhaven. Control of the Silver-Weir means control of grain, iron ore, and river barges—the lifeblood of two rival civilizations.

### The Two Nations

#### The Free League of Orenthia (South & Riverlands)
A proud confederation of six merchant city-states, river guilds, mountain abbeys, and highland clans governed by the **Orenthia Senate**. Orenthia treasures civic autonomy, maritime trade, and pluralistic culture—from the bustling quays of **Sunhaven Port** to the cloisters of **Highspire Abbey** and the dwarven forges of **Brassgate Citadel**.

Its greatest weakness is mercantile myopia. Thirty winters before the game begins, during the **Great Winter Famine**, frost destroyed the northern Vaelorian harvests. When northern envoys begged Orenthia for emergency river grain, the Senate—fearing price spikes and debt defaults—closed the Emerald Bridge river locks and let thirty-two thousand Vaelorians starve. Orenthia's younger generation barely remembers the famine; Vaelor never forgot.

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

The playable world spans **34 interconnected maps** across eight regional zones, all anchored around `world_overworld` and reachable from the prologue's `red_lantern_camp`—featuring **11 dungeon rune-switch puzzles** (`21` switches & `11` secret vault chests), **14 monument lore plaques**, and **120 total chests** (**109 regular chests + 11 secret vault chests**):

| Region | Maps | Narrative & Mechanical Role |
|---|---|---|
| **Overworld** | `world_overworld` | Painted strategic travel map connecting every unlocked hub across Orenthia and Vaelor. |
| **Greenhollow Borderlands** | `red_lantern_camp`, `willow_shrine`, `greenhollow_village`, `border_watch_road`, `sunken_reliquary` | Act 0–I opening arc: the false-flag massacre, the childhood shrine pact, Garrick & Liora's refuge, and the Twin Seals' awakening. |
| **Sunhaven Coast** | `sunhaven_port`, `sunhaven_docks`, `silverweir_ferry_crossing`, `corsair_cove`, `sunken_aqueduct` | Vibrant southern trade hub, river corsairs, first tactical war battle (`war_01`), and the site of Soren's fateful separation. |
| **Fortress Alabaster (HQ)** | `fortress_courtyard`, `fortress_great_hall`, `fortress_market_wing`, `fortress_docks_garden` | The 4-tier evolving island castle: War Council, Stone Tablet of Embers, Blacksmith, Multi-Slot Rune Sanctuary, Tavern Dice & Banner & Crown Cards, Iron Skillet Arena, Ferry & Blink Fast-Travel. |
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
| `elena` | **Elena Maris** | *Architect of the Silver River* — Chief Strategist / Compass-Headed Cane (`M`) | Former naval strategist of the northern war academy who resigned after Malakor weaponized her siege charts, then lost her Orenthian commission when Lord Corvus silenced her audit of the Senate's grain manifests. Matches wits with Soren across eight campaigns. |
| `liora` | **Liora Vance** | *Spear of Greenhollow* — Adoptive Sister & Quartermaster / Willow-Shaft Halberd (`M`) | Fierce, warmhearted anchor of Kaelen and Soren's childhood who keeps Fortress Alabaster fed and whole. Her near-fatal wound in Act III (`ch15`) becomes the emotional fulcrum of the True 108-Star Ending. |
| `garrick` | **Garrick Thorne** | *The Iron-Scarred Lion* — Veteran Mercenary & Trainer / Ashen Cleaver Greatsword (`S`) | Broad-shouldered mercenary captain who served beside Kaelen's foster father twenty years ago and refused Lord Corvus's gold; drills farmboys into disciplined soldiers without losing his gallows humor. |
| `talia` | **Talia Wren** | *Feather of the Whispering Pines* — Border Tracker & Scout Master / Cedar-Horn Longbow (`L`) | Forester and border tracker raised in the tall pines near Cedarvale who can read a regiment's strength from hoofprints in wet clay; bonds deeply with Garrick and Fenris. |
| `brennan` | **Brennan Oakhart** | *Shield of the Millbridge* — Vanguard & Fortress Guard / Oakbound Warmaul (`S`) | Gentle giant of a millwright's son from Greenhollow who enlisted in the Red Lantern brigade solely so his younger brothers wouldn't have to; faces Kaelen in `duel_02` before pledging his timber-bound warmaul to Fortress Alabaster. |
| `mireille` | **Mireille Halstead** | *Silver-Willow Apothecary* — Field Apothecary & Healer / Apothecary's Willow Censer (`L`) | Older sister to Soren Halstead and trained field apothecary of Highspire Abbey's river infirmary; tends wounded on both sides of the Silver-Weir and joins Kaelen to pull her brother back from the abyss. |
| `torin` | **Torin Ironbrow** | *Master of the Ember Anvil* — Master Blacksmith / Cinderpeak Sledge (`S`) | Stubborn master bladesmith exiled from Cinderpeak's guild hall after refusing to forge siege rams for Prince Malakor's slave-miners; sharpens all 108 Stars' weapons up to Level 16 with Iron, Copper-Bronze, Silver, and Golden Mythril hammers. |
| `seraphina` | **Seraphina Dusk** | *Keeper of the Fractured Seals* — Runologist & Rune Master / Codex of Quiet Stars (`L`) | Enigmatic runologist who spent a decade excavating the Sunken Reliquary and knows the true history of the Twin Seals; attaches and inscribes multi-slot Runes (`Head` / `R-Hand` / `L-Hand`) for the entire army while studying whether the Shattered Covenant can ever be mended. |
| `vesper` | **Vesper Vane** | *Captain of the Silver-Weir* — River-Boat Captain & Courier / Tidebreaker Cutlass (`S`) | Dashing Sunhaven courier, lockpick, and river-boat captain who ran blockades and Senate secrets between Sunhaven and Corsair Cove for ten years without losing a passenger; ferries the Ashen Banner across the Silver-Weir River. |
| `cedric` | **Cedric Hale** | *Warden of the East Pike* — Border Garrison Lancer / Riverguard Partisan (`M`) | Former junior sergeant of the Orenthian border garrison who disobeyed orders to burn a neutral village during the opening skirmishes; formal, meticulous, and devoted to writing letters to his mother in Sunhaven every seventh eve. |
| `nyx` | **Nyx Veil** | *The Whispering Magnifier* — Private Investigator & Detective / Twin Stiletto Pens (`M`) | Unflappable private investigator from Orenthia's canal quarter who tracks missing persons, forged treaties, and rumors of unrecruited Stars from Fortress Alabaster's Detective Desk. |
| `rowan` | **Rowan Emberkettle** | *Sovereign of the Hearth-Pan* — Master Chef / Cast-Iron Cleaver (`S`) | Boisterous travelling chef who believes wars are won by hot broth as much as steel; transforms Fortress Alabaster's mess hall into a legendary culinary showdown arena. |
| `dante` | **Dante Sterling** | *The Six-Sided Gentleman* — Gambler & Dice Master / Ivory-Hilt Throwing Knives (`L`) | Silk-vested gambler and former Orenthian banker who lost his title exposing crooked war-bond speculators and runs Fortress Alabaster's lively Crown-and-Cup dice parlor. |
| `isolde` | **Isolde Frost** | *Glacier-Axe Valkyrie* — Frostwatch Shieldmaiden / Rimefang Bearded Axe (`S`) | Tall shieldmaiden of the Frostwatch Highland clans sent south to verify whether Orenthia's rebellion had backbone enough to stand against Vaelor; blunt, honorable, and fiercely protective of the weak. |
| `orion` | **Orion Blink** | *The Absentminded Wayfarer* — Space-Folding Mage & Teleporter / Star-Mirror Rod (`L`) | Chronically lost space-folding mage who sneezes himself across provinces during pollen season and whose Blinking Mirror grants the Liberation Army instant fast-travel across Orenthia and Vaelor. |
| `fenris` | **Fenris Ashenpaw** | *Silverfang of Wolf Ridge* — Highland Wolf-Kin Tracker / Ashen Knuckle-Claws (`S`) | Proud, swift-footed wolf-kin tracker of the Highland Silverfang pack whose mountain village was raided by Prince Malakor's outriders; bonds with Talia and silently guards Fortress Alabaster's gardens by moonlight. |
| `aeliana` | **Aeliana Voss** | *Crimson Dragoon of the Senate* — Former Senate Guard Lancer / Voss-Crest Glaive (`M`) | Eldest daughter of House Voss, stripped of her Senate guard commission when she publicly accused Lord Corvus of selling Orenthian border forts to Vaelor; drills Fortress Alabaster's lancers alongside Garrick while watching over her younger sister Helena. |

### The Five Key Antagonists
- **Soren Halstead (`soren`)** — *The Reluctant Sovereign*: Kaelen's sworn brother and bearer of the Seal of Crown. Haunted by the Red Lantern massacre and Vaelor's famine history, Soren concludes that weak democracies and sadistic princes will bleed both nations dry forever. He infiltrates Vaelor, topples Malakor's faction from within, and assumes the Iron Throne—willing to become a tyrant for one generation so no child ever leaps from a burning cliff again.
- **Prince Malakor (`malakor`)** — *The Iron Hound*: Sadistic Vaelorian crown prince who colludes with Lord Corvus to stage the Red Lantern false-flag slaughter. Even after Soren outmaneuvers him politically, Malakor turns his fanatic Iron Vanguard into a roving engine of terror, culminating in the Act III 18-hero Night Raid (`boss_malakor_vanguard`) and `duel_05`.
- **Lord Corvus (`corvus`)** — *The Velvet Viper*: Corrupt Orenthian Senator who profited from the Great Winter Famine and secretly sells out the Youth Border Brigade to secure wartime grain monopolies. Exposed in Act II and broken in Act III.
- **General Cassian Falk (`cassian`)** — *Shield of the North*: Weathered 40-year-old Vaelorian veteran—a ditch-digger's son who survived the Great Winter Famine at age ten on boiled bark while his younger sister froze waiting for southern grain—who rose on merit to Imperial General. Despises Malakor's cruelty, respects Soren's reforms, and faces Kaelen in an honorable duel on Frostwatch Ridge (`duel_06`) before helping spare Ironcrown's civilians.
- **The Shattered Covenant (`covenant_shade`)** — *The Hollow Law*: Ancient mythic war-spirit born from the sundered Twin Seals. Manifests in the Vault of Covenants (`ch18_vault_of_covenants`) as the final 6-hero RPG boss, seeking to force Kaelen and Soren to annihilate one another.

---

## 5. The 20-Chapter Story Architecture (Acts 0–4)

| Ch | ID | Act | Title | Key Set-Pieces & Milestones |
|---:|---|---:|---|---|
| 0 | `ch00_prologue` | 0 | Red Lanterns on the Gorge | False-flag massacre; `duel_01`; Cliff Leap (`cg_red_lantern_leap`). |
| 1 | `ch01_willow_pact` | 1 | Oath Beneath the Willow | Reunion at Willow Shrine; Garrick, Talia, Liora join; border dragoon ambush. |
| 2 | `ch02_sunken_seals` | 1 | The Sunken Reliquary | Twin Seals awaken (`cg_twin_seals`); Elena & Vesper join in Sunhaven. |
| 3 | `ch03_sunhaven_betrayal` | 1 | Tides of Silver-Weir | Aqueduct ambush; `duel_02` (Brennan); `war_01` (Ferry Crossing); Soren separates. |
| 4 | `ch04_the_ashen_banner` | 1 | Raising the Ashen Banner | Claim Fortress Alabaster (`cg_raising_banner`); **Castle Tier 1** (*Crumbled Bastion*) unlocks. |
| 5 | `ch05_senate_of_vipers` | 2 | The Senate of Vipers | Senate Undercroft espionage; Soren revealed as Imperial Tactician; `war_02` (Emerald Bridge). |
| 6 | `ch06_mist_of_mirefen` | 2 | The Mist of Mirefen | Relieve Mirefen Outpost; `war_03` (Mirefen Shallows); **Castle Tier 2** (*Rising Keep*) unlocks. |
| 7 | `ch07_bell_of_highspire` | 2 | Bells of Highspire Abbey | Purge Plague Catacombs; `duel_03` (Lord Varek, Highspire Cloister); Isolde & Orion join. |
| 8 | `ch08_iron_and_ember` | 2 | Forge of Brassgate | Ember Foundry crisis; `war_04` (Siege of Brassgate Pass — Elena vs. Soren). |
| 9 | `ch09_crown_of_blood` | 2 | The Crown of Blood | Soren's coup (`cg_soren_coronation`); `duel_04` (Brothers' Parley); **Castle Tier 3** (*Grand Citadel*) unlocks. |
| 10 | `ch10_scourge_of_malakor` | 3 | The Red Harvest | Malakor's rogue rampage; `war_05` (Cedarvale Crossing); Corvus's reckoning. |
| 11 | `ch11_night_raid_vanguard` | 3 | Night of Eighteen Blades | **3-Party / 18-Hero Raid Boss** (`boss_malakor_vanguard`, `cg_night_raid_vanguard`) + `duel_05` vs. Malakor. |
| 12 | `ch12_white_bastion` | 3 | The White Bastion | **Castle Tier 4** (*Sovereign Fortress*); `war_06` (Storming Iron Pass Fort). |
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
   - **Outcome**: Peace is won at a heartbreaking price. Soren dies reconciled in Kaelen's arms beneath the willow tree, whispering that Kaelen proved kindness could outlast iron. Liora recovers only if 90+ Stars stood by her; otherwise her memory guides the rebuilding riverlands. Kaelen lays Soren's snapped sword beside the stone shrine at sunset (`cg_ending_normal`, `bgm_epilogue_108`).
3. **Bad Ending — `"The Empty Throne"` (`ending_bad`)**
   - **Requirements**: Lose `duel_07` to Soren, abandon the burden at the Eve of Ironcrown, OR complete `ch18` having recruited fewer than 60 Stars while embracing ruthless dominion choices.
   - **Outcome**: The Curse of Collision completes itself. One brother sits alone in rain-drenched Ironcrown Palace over an exhausted empire and a broken League, an empty crown resting on cold marble as grey ash drifts through shattered stained glass (`cg_ending_bad`, `bgm_tragedy`).

---

## 6. The 108 Stars of Destiny Philosophy

- **36 Heavenly Stars (Vanguard & Pillars)**: Major story companions, generals, strategists, and faction leaders who shape the campaign's spine.
- **72 Earthly Stars (The Living World)**: Cooks, blacksmiths, dice sharks, botanists, musicians, archivists, ferrymen, runaway imperial conscripts, eccentric inventors, and borderland farmers.
- **Fair Recruitment Design**: **81 Stars** are directly playable in 6-hero combat (with **82** bespoke `64×64` battle hero sprites including Soren); non-combat Stars enrich Fortress Alabaster services, unlock passive war-battle buffs, run minigames, and appear in army brigades. Every Star is organically discoverable via towns, dungeons, castle upgrades, or **24 multi-stage side quests** (`85` stages), with **no hidden unfair lockouts** before the clearly telegraphed Point of No Return (`ch16_eve_of_ironcrown`).
- **The Stone Tablet of Embers**: Stands in `fortress_great_hall`, inscribed automatically as each Star joins—giving players a clear constellation tracker, recruitment hints (via Detective Nyx Veil's Silhouette Caseboard), and an unforgettable credits roll-call.

---

## 7. Core Mechanical Pillars

### 1. 6-Hero Turn-Based Combat & 18-Hero Night Raid
- **Formation & Weapon Ranges**: 3 Front Row + 3 Back Row slots. `S` (Short) attacks from front to enemy front; `M` (Medium) reaches across rows; `L` (Long) strikes any target from either row.
- **Multi-Slot Runes & Unite Attacks**: Characters equip elemental, martial, support, and True Seal Runes (**45 total**, carrying **79 Spells** and **78 Passive Effects**) across **Head / R-Hand / L-Hand** slots with 4-tier spell charges and full Detach support, alongside **60** signature multi-character **Unite Attacks** expressing character bonds (e.g., *Twin Willow Strike*, *Silver-Weir Broadside*, *Iron & Ember*).
- **3-Party Raid Boss (`ch11_night_raid_vanguard`)**: Players assemble 3 distinct 6-hero squads (18 Stars) to break Prince Malakor's Iron Vanguard across three synchronized battle phases—giving bench favorites their shining moment.

### 2. 1v1 Psychological Duels (7 Iconic Encounters)
- Rock-Paper-Scissors with heart: **Attack** beats **Wild Attack** (counter), **Wild Attack** breaks **Defend**, **Defend** absorbs **Attack** and builds counter-resolve.
- Every opponent broadcasts subtle character-driven **dialogue tells** before each round, rewarding attentive reading—with **Duel Flawless Honors** for zero-damage victories.
- Special scripted dramatic climax in `duel_07`: defending 3 consecutive turns with all 108 Stars united triggers the True Ending's curse-shattering miracle.

### 3. Tactical Army War Battles (8 Campaigns)
- Turn-based grid warfare featuring terrain bonuses, Infantry / Cavalry / Archer / Mage / Navy / Support divisions led by recruited Stars, Flanking bonuses (`+25%`), Unit Wait (`[F]`), Tactical Undo Move (`[Z]`), War Runes, and special Strategist Commands issued by Elena Maris.
- All 8 campaigns are replayable at Fortress Alabaster's **War Sand-Table Replay Archive** in isolated exhibition mode without disturbing main-story state.

### 4. Fortress Alabaster (4-Tier Castle Progression & Morale Bonuses)
- **Tier 1 — Crumbled Bastion (`ch04`, 1–24 Stars)**: Ruined keep reclaimed — Inn, Storage Vault, War Council Room & War Sand-Table Replay Archive, Stone Tablet of Embers, Blacksmith (**Iron Hammer**, Lv 1–6), and Dynamic Dawn / Noon / Dusk lighting (`[V]`).
- **Tier 2 — Rising Keep (`ch06`, 25–54 Stars)**: Market Wing opens — Item/Armor/Rune Shops, Appraisal Desk, **Fortress Workshop & Synthesis** (**18 recipes**), **Expedition Dispatches** (**12 regional missions**), Tavern with **Chinchirorin Crown-Dice** & **Banner & Crown** 3×3 Tabletop Card Game (**24 cards / 6 rivals**), Blacksmith (**Copper-Bronze Hammer**, Lv 7–10). *Morale Bonus*: `+1` Army ATK/DEF, `5%` shop discount, `+25` Inn Rest Temp HP, `+5%` XP.
- **Tier 3 — Grand Citadel (`ch09`, 55–84 Stars)**: Docks & Garden bloom — River Ferry Network, **Iron Skillet Culinary Cook-Off Arena** (**6 rivals / 30 recipes** in 5×2 course grids, `bgm_cooking_showdown`), Bathhouse, Orchard & **Silver-Weir Fishing Pier** (**16 species across 4 docks**), **Fortress Bounty Board** (**12 hunts D→SS**), Suggestion Box (**48 letters**), Blacksmith (**Silver Hammer**, Lv 11–13). *Morale Bonus*: `+2` Army ATK/DEF, `10%` shop discount, `+60` Inn Rest Temp HP, `+10%` XP.
- **Tier 4 — Sovereign Fortress (`ch12`, 85–108 Stars)**: Full festival plaza, Teleport Mirror fast-travel, **7-Tab Grand Library & Music Hall** (CG Gallery, Bestiary, **12 World Codex Scrolls**, **12 Collectible Old Books Vol. I–XII**, 108 Companion Bonds, 40-Track Music Hall, **Hall of Embers** 24 Medals), **Fortress Alabaster Theater** (**4 castable plays / 32 beats / 128 Star-personality lines**), **4-Tier Arena Boss Rush Gauntlet**, **Clara Meridian's 7-Region Political Atlas & Trade Arbitrage**, Master Forge (**Golden Mythril Hammer**, Lv 14–16 + 5 Elemental Tempers), and Detective Nyx Veil's Silhouette Caseboard. *Morale Bonus*: `+4` Army ATK/DEF, `15%` shop discount, `+120` Inn Rest Temp HP, `+20%` XP.

---

## 8. Audio-Visual Direction, Verification & Live Telemetry

- **Visual Identity**: Late-90s PS1 painterly watercolor & crisp ink aesthetic rendered natively at `1280×720` with HiDPI `expand` scaling verified across `1280×720`, `1280×800` (MacBook Pro 16:10 Retina), `1707×720` (Ultrawide), and `1920×1080` (**51/51 UI Layout Audit views** + **121 live-DOM visual regression views**, `0` issues). Powered by **140 Nano Banana 3 painted masterworks** (**113 bust portraits**, **15 battle/duel backdrops**, **12 canon-locked 16:9 story CGs**), **112 overworld walksheets**, **82 battle hero sprites**, **58 enemies + 20 bosses** (`78` total), **10 Studio Architectural Biome Tilesets** (`512×512`), **39 props**, and **36 bespoke 32-bit UI sprites** (8 facility emblems, 8 elemental seals, 8 combat status badges, 6 war units, 3 star icons, cursor, frame & app icon).
- **Musical & Foley Identity**: **95/95 studio-mastered OGG audio tracks** — **40 seamless orchestral BGM tracks** (`bgm_title` through `bgm_epilogue_108`, `28.8s–37.9s`, `max_loop_seam=0.0176`) shifting dynamically from pastoral flutes and port accordions to tense war drums, cathedral choirs, and the tragic willow motif shared by Kaelen, Liora, and Soren, paired with **55 physical-modeling Foley SFX** (`max_peak=0.9290`, `max_dc=0.000615`, verified in-context by `harness/audit_audio_mix.py`).
- **Verification & Craft Rigor**: Validated by **18 automated CI verification gates**, **61 autonomous Critic Cycles**, **46,729 automated Godot 4.7.2 assertions** (`46,700+`; `0` failed), **14-scene 0-orphan Memory Audit (`42` cycles)**, **9,836 cross-database checks across 20 JSON registries**, **68/68 live 34-map mounts**, **174-check adversarial edge-case & gamepad hardening**, **2,640 Monte Carlo balance trials**, and a **150-check live interactive playthrough simulator**.
- **Authored Content & Live-Verified Playtime Telemetry** (`harness/playtest_telemetry.py`):
  - **165,093 grand total authored words**: **151,586** dialogue words across **345/345 wired scenes** (`4,104` lines, `557` choices: `37` main story `35,978`w, `108` recruitments `36,241`w, `108` companion bonds `52,835`w, `92` castle & world banters `26,532`w) plus **13,507** lore words (`12` Old Books `3,826`w, `12` World Codex Scrolls `4,005`w, `48` Suggestion Box Letters `5,676`w).
  - **Critical Path (`17.49h` / ~66,862 words read)**: `6.19h` narrative & cutscenes · `2.46h` exploration, puzzles & plaques · `6.10h` combat, bosses, raid, duels & wars · `2.74h` Fortress Alabaster pillars.
  - **Standard Thorough (`25.00h` / ~93,139 words read)**: `8.62h` narrative & cutscenes · `3.50h` exploration, puzzles & plaques · `7.31h` combat, bosses, raid, duels & wars · `5.56h` Fortress Alabaster pillars.
  - **100% Completionist (`41.45h` / 165,093 words read)**: `15.29h` narrative & cutscenes (`14.04h` full dialogue script at 180 WPM) · `4.91h` exploration, 11 dungeon rune puzzles & 14 plaques · `9.10h` combat, 20 major bosses, 18-hero Night Raid, 7 duels & 8 army wars · `12.15h` Fortress Alabaster & 16-Pillar Mastery.
  - **Simulated Campaign Curve**: `160` battles including `20` major bosses, ending at Party Level **`59`** with balanced **`1.17×`** core Potch surplus (`1,034,105` earned) and **`1.31×`** completionist Potch surplus (`1,235,663` earned vs. `941,950` sinks).
