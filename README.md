> [!CAUTION]
> # 🛑 DO NOT CONTACT ME IN GAME ABOUT THIRD-PARTY CONTENT OR ADD-ONS 🛑
> **This means no tells, no party chat, no linkshell chat. Do not bring it up in game at all.**

# SkillchainsPlus

**Skillchain display and automation for Windower 4.**
Based on Ivaar's *SkillChains*, extended by Cypan, and maintained by Linktri @ Asura.

> 📖 **New here?** The [User Manual](MANUAL.md) walks through everything end to end: the display, how the automation decides, every mode, and setting up your jobs.

SkillchainsPlus tracks skillchain properties on your target and shows the open window, the burst elements, and every weapon skill you have that can close the chain. You can also let it run skillchains, magic bursts and Chain Affinity for you.

It only tracks actions by **you, your party or alliance, and their pets**. Skillchains by anyone else are ignored.

---

## Installation

1. Copy the whole folder to `Windower/addons/SkillchainsPlus/`. You need every file: `SkillchainsPlus.lua`, `display.lua`, `jobs.lua`, `setup.lua`, `linkui.lua`, `nukes.lua`, `skills.lua`, `images/`, and `data/`.
2. `//lua load skillchainsplus`
3. On first load, the addon creates `data/<YourCharacter>_jobs.lua`, your job setup file (see [Job configuration](#job-configuration)). If you used an earlier version, your old `<YourCharacter>.lua` is converted into it automatically.

---

## Setup window

`//sc setup` opens a window for setting everything up without editing files.

- **Job Setup:** pick each job's weapon skills by clicking. Click a weapon skill on the left, then a list on the right (Opener, Preferred closers, Spam, Cleave…) to add it. Click one in a list to remove it; right-click it to move it earlier. **Hover any weapon skill to see every skillchain it makes with your other weapon skills**, in both orders, highest level first.
- **Planner:** explore skillchains with *any* weapon skills, not just yours.
  - *Build a chain:* pick a weapon type and weapon skill for step 1, then step 2 (and 3). Each list shows what every weapon skill of that type would make after the step before, best first.
  - *Find weapon skills:* pick a skillchain (Light, Fusion, Distortion…) and two or three weapon types, and see every combination that makes it. Ones you have are listed first.
- **Session:** every mode, the magic burst elements and the zone setting as on/off buttons. Hover a button to read what it does.

The weapon skill list shows the ones you've had on each job. The game only reveals the weapon skills for the weapon in your hand, so equip each weapon once on a job and SkillchainsPlus remembers them.

## The display

The display uses the same look as EnemyBar2: bold stroked text, no background box, and a coloured timer bar.

```
Step 2  →  Ruthless Stroke
[■■■■■■■■■■■■■■■□□□□□]  Go!  5.2s
Liquefaction   MB Fire
» Ruthless Stroke         Lv.2 Fusion
   Savage Blade           Lv.1 Scission

SC+  AUTO  BUDDY  MB
```

| Part | What it shows |
|---|---|
| **Header** | Current step and the action that made it |
| **Timer bar** | Red **Wait** until the window opens, green **Go!** while you can close, blue **Burst** after a closing skillchain |
| **Properties** | Active skillchain properties, plus magic-burst elements from step 2 on |
| **Closers** | Every weapon skill, Blue Magic spell or pet skill that continues the chain, highest level first. **»** in gold marks the one automation will use |
| **Mode line** | `SC+` followed by every automation mode that is on. Shows `SC+ idle` when nothing is on and a box is enabled; otherwise hidden while idle |

### Display commands

| Command | Effect |
|---|---|
| `//sc move` | Toggles move mode. Drag the display and the mode line, then run `//sc move` again to save |
| `//sc modes` | Shows or hides the mode line |
| `//sc box [off\|10\|25\|50\|75\|100]` | Dark box behind the skillchain display at that opacity. With no value it steps through off → 10 → 25 → 50 → 75 → 100. Off by default. The box is a fixed size, big enough for the most the display can show, and stays up between skillchains |
| `//sc box modes [...]` | Same for the mode line. With either box on, the mode line always shows, reading `SC+ idle` when no modes are on. With both off, it's hidden while no modes are on |
| `//sc box autohide` | Toggles hiding the boxes (and the `SC+ idle` line) when nothing is happening, like the display without a box. Off by default |
| `//sc modes attach` | Puts the mode line back above the skillchain display (it follows the display until you drag it away) |
| `//sc font <name>` | Font (default `Arial`) |
| `//sc size <n>` | Font size (default `10`) |
| `//sc width <n>` | Timer bar width (default `220`) |
| `//sc burst` · `props` · `step` · `timer` | Toggles that part of the display (saved per job) |
| `//sc weapon` · `spell` · `pet` | Toggles listing weapon skills, SCH/BLU spells, or SMN/BST pet skills (saved per job) |
| `//sc aeonic` | Assumes other players' aeonic weapons are active |
| `//sc save [all]` | Saves settings for this character, or for all characters |

---

## Automation

### Main modes

| Command | Effect |
|---|---|
| `//sc auto` | Auto skillchain: closes when it can, otherwise opens with `defaultws` (or `tpws` above 2000 TP) |
| `//sc spam` | Uses `spamws` whenever you have 1000 TP |
| `//sc cleave` | Spam mode using `cleavews` |
| `//sc autonuke` | Casts a magic burst during the burst window |
| `//sc status` | Lists active modes in chat |
| `//sc reload` | Reloads the addon and resets all modes |
| `//sc keepmodes` | Toggles whether modes stay on when you zone (on by default) |
| `//sc lead <0-3>` | Sends the next weapon skill this many seconds before the window opens (default `0`). With no number, shows the current value |
| `//sc import` | Rebuilds your job setup file from your old `<YourCharacter>.lua` |

### Modifiers

| Command | Effect |
|---|---|
| `//sc buddy` | Waits for the engaged party member with the highest TP to weapon skill |
| `//sc ignore <name>` / `watch <name>` | Leaves a party member out of buddy mode / puts them back in |
| `//sc prefer` | Closes with `preferws` when it's an option |
| `//sc strict` | Closes **only** with `preferws` |
| `//sc open` | Only opens skillchains |
| `//sc close` | Only closes skillchains |
| `//sc endless` | Uses a Lv.1 or Lv.2 closer when available, so the chain keeps going |
| `//sc ultimate` | Only closes when the result is a Lv.4 skillchain |
| `//sc starter` | Opens each fight once with `starterws` |
| `//sc melee` / `ranged` | Uses only melee / only ranged weapon skills |
| `//sc light` / `dark` | Closes only light-based / dark-based skillchains |
| `//sc am` | Keeps Aftermath Lv.3 up with `amws` |
| `//sc mb` | Holds the close until the end of the window, to leave room for magic bursts |
| `//sc chaff` | **BLU:** uses Chain Affinity with whichever `chainaffws` spell closes the highest-level skillchain |
| `//sc ongo` | Only bursts Scission, Gravitation, Darkness and Umbra, with earth nukes |
| `//sc innin` / `yonin` | Turns to stay behind / in front of the mob while in range |
| `//sc whilecasting` / `whilereadies` | Spam mode that fires when the mob starts casting / readies a TP move |

### Combos

| Command | Same as |
|---|---|
| `//sc party` | `auto` + `buddy` |
| `//sc partyam` | `auto` + `buddy` + `am` |
| `//sc partymb` | `auto` + `buddy` + `mb` |

### Magic burst element toggles

`//sc fire` · `ice` · `wind` · `earth` · `thunder` · `water` · `lightness` · `darkness`

Each command turns that element off for autonuke, or back on.

### In-game macros

```
/console sc autoskill   -- uses the chosen closer (or the opener)
/console sc autoburst   -- casts the magic burst for the current chain
/console sc spamskill   -- uses spamws
```

### Buddy mode across your characters

When buddy mode is on, each of your characters tells the others when its Aftermath wears off or when a debuff stops it from weapon skilling. The others then skip it until it can go again. This works between characters on the **same PC** through Windower IPC.

---

## Job configuration

`data/<YourCharacter>_jobs.lua` defines the following for each job:

| Setting | Used for |
|---|---|
| `defaultws` | Opening a new skillchain |
| `tpws` | Opening when you have more than 2000 TP |
| `spamws` | Spam mode |
| `cleavews` | Cleave mode |
| `starterws` | The first weapon skill of each fight (starter mode) |
| `preferws` | Preferred closers (prefer / strict modes) |
| `amws` | Keeping Aftermath Lv.3 up |
| `chainaffws` | **BLU:** spells to use with Chain Affinity |
| `petws` | **BST/SMN:** pet skills used to open |

Each list is checked in order, and the first one you can use right now is picked. You can list several weapon skills to cover different weapons.

Each job can also set `fastcast` (the delay before an autonuke) and `nukeswap` (a GearSwap command to send before a magic burst). Shared timings such as `bursttime` and `tagdelay` are in the `general` section. After editing, run `//sc reload`.

---

## Troubleshooting

| Command | Shows |
|---|---|
| `//sc chaffdebug` | Chain Affinity recast, and which `chainaffws` spells are set |
| `//sc chaffcoverage` | Skillchain properties your set Chain Affinity spells cover |
| `//sc debug` | Toggles chat messages saying why spam mode is holding |
| `//sc allrecasts` | Every active ability recast ID |

---

## Credits

- **Ivaar**: SkillChains (BSD 3-Clause)
- **Cypan**: SkillChains Plus automation
- **Linktri @ Asura**: Chain Affinity, prime weapon skills, EnemyBar2-style display, v3 rewrite
- Element colours by **Sammeh**
