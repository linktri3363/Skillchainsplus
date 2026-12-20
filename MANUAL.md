# SkillchainsPlus — User Manual

This manual covers SkillchainsPlus from install to advanced setup: what the display shows, how the automation decides what to do, every mode, and how to set up each job. For a one-page command list, see the [README](README.md).

## Contents

1. [What SkillchainsPlus does](#1-what-skillchainsplus-does)
2. [Installing and first run](#2-installing-and-first-run)
3. [Skillchain basics](#3-skillchain-basics)
4. [Reading the display](#4-reading-the-display)
5. [Customising the display](#5-customising-the-display)
6. [How the automation works](#6-how-the-automation-works)
7. [Modes reference](#7-modes-reference)
8. [Your job configuration file](#8-your-job-configuration-file)
9. [Magic bursts (autonuke)](#9-magic-bursts-autonuke)
10. [Blue Mage: Chain Affinity](#10-blue-mage-chain-affinity)
11. [Buddy mode (party turn-taking)](#11-buddy-mode-party-turn-taking)
12. [Pet jobs (BST / SMN)](#12-pet-jobs-bst--smn)
13. [Innin and Yonin facing](#13-innin-and-yonin-facing)
14. [Macros](#14-macros)
15. [Example setups](#15-example-setups)
16. [Troubleshooting](#16-troubleshooting)
17. [Files reference](#17-files-reference)

---

## 1. What SkillchainsPlus does

SkillchainsPlus has two halves:

- **A display.** It watches the weapon skills, spells and abilities that you, your party and alliance (trusts and pets included) land on your target. Anyone outside your alliance is ignored. When one starts or continues a skillchain, it shows the skillchain window, the properties in play, the magic-burst elements, and which of your weapon skills can continue the chain.
- **Automation (optional).** It can use weapon skills for you: opening chains, closing them, spamming one weapon skill, keeping Aftermath up, taking turns with your party, using Chain Affinity on BLU, and casting magic bursts.

The display is always on. Automation does nothing until you turn on a mode such as `//sc auto` or `//sc spam`.

---

## 2. Installing and first run

1. Put the addon in `Windower\addons\SkillchainsPlus\`. Either clone the repo there or copy every file and folder:
   `SkillchainsPlus.lua`, `display.lua`, `jobs.lua`, `setup.lua`, `linkui.lua`, `nukes.lua`, `skills.lua`, `images\`, `data\`.
2. In game, type `//lua load skillchainsplus`.
   To load it on every login, add `lua load skillchainsplus` to `Windower\scripts\init.txt`.
3. On first load the addon creates **`data\<YourCharacter>_jobs.lua`**, your **job setup file**, where you choose the weapon skills for each job ([section 8](#8-your-job-configuration-file)). It starts from the defaults in `data\auto.lua`, or from your old `<YourCharacter>.lua` if you used an earlier version.
4. Your display and style settings are saved in `data\settings.xml`, separately for each character.

To update the addon, run `git pull` in the folder (or copy the new files over), then `//sc reload` in game. Updates never overwrite your job setup file.

> **Modes stay on** when you zone. They reset when you reload the addon or log in. (`//sc keepmodes` switches to resetting on zone too.) Your job setup and display settings are always kept.

---

## 3. Skillchain basics

These are the terms the rest of this manual uses.

- **Opener.** The first weapon skill (or spell, or pet move) in a chain. It leaves **skillchain properties** on the mob, such as Fragmentation or Scission.
- **Window.** After an opener there's a short **wait** of about 3 seconds, then a window of several seconds in which the next action can **close** the skillchain. Each later step gets a slightly shorter window.
- **Closing.** If the next action's properties combine with the ones on the mob, a skillchain goes off. Skillchains have levels:
  - **Lv.1:** Liquefaction, Impaction, Detonation, Scission, Reverberation, Induration, Compression, Transfixion
  - **Lv.2:** Fusion, Fragmentation, Gravitation, Distortion
  - **Lv.3:** Light, Darkness
  - **Lv.4:** Radiance, Umbra (aeonic weapons with Aftermath)
- **Step.** Each successful close makes the next step: step 1 is the opener, step 2 is the first skillchain, and so on. A chain can keep going as long as each close creates a new combination. Light and Darkness can only be continued by Light or Darkness.
- **Magic burst.** After a skillchain, spells of the matching elements do extra damage during the burst window.

SkillchainsPlus knows the properties of every weapon skill, including aeonic and prime weapon skills, plus SCH Immanence elements, Blue Magic and pet abilities.

---

## 4. Reading the display

```
SC+  AUTO  MB                         <- mode line
Step 2  >  Savage Blade               <- header
[■■■■■■■■■■■■□□□□□□]  Go!  5.2s       <- window bar
Fusion   MB Fire Light                <- properties + burst elements
» Savage Blade           Lv.3 Light   <- closers (» = the one automation will use)
   Requiescat            Lv.2 Gravitation
   Circle Blade          Lv.1 Impaction
```

| Part | Meaning |
|---|---|
| **Header** | The current step, and the action that made it |
| **Bar: red, "Wait"** | Too early. Anything used now won't close the chain. The bar empties as the wait runs out |
| **Bar: green, "Go!"** | The window is open. Use a closer before the bar runs out |
| **Bar: blue, "Burst"** | A skillchain just went off. This is the magic-burst window |
| **Properties** | Properties on the mob. From step 2 on, the **MB** part lists the elements that will magic burst |
| **Closers** | Every weapon skill you have (plus BLU/SCH spells or pet moves if enabled) that would continue the chain, highest level first. The **»** in gold marks the one automation would use with your current modes |
| **Mode line** | `SC+` followed by every automation mode that's on |

When there's no skillchain on your target, the display hides itself. If a box is enabled, it stays up and the mode line shows `SC+ idle`.

---

## 5. Customising the display

| Command | What it does |
|---|---|
| `//sc move` | Move mode. A sample display appears; drag it, and the mode line, with the mouse. Run `//sc move` again to save |
| `//sc modes` | Show or hide the mode line |
| `//sc modes attach` | Put the mode line back above the display. It follows the display until you drag it elsewhere |
| `//sc font <name>` | Font (default `Arial`) |
| `//sc size <n>` | Font size (default `10`) |
| `//sc width <n>` | Window bar width in pixels (default `220`) |
| `//sc box <off\|10\|25\|50\|75\|100>` | Dark box behind the display, at that opacity. `//sc box` alone steps through the values |
| `//sc box modes <...>` | Same, for the mode line |
| `//sc box autohide` | Hide the boxes (and `SC+ idle`) when nothing is happening |
| `//sc save` / `//sc save all` | Save settings for this character / for all characters |

The box is a fixed size, big enough for the most the display can ever show, so it doesn't jump around. After changing the box setting, a sample display shows for a few seconds so you can see the result.

### Per-job display toggles

Each of these switches one part on or off **for your current job only**. Settings save automatically.

| Command | Part |
|---|---|
| `//sc step` | Header |
| `//sc timer` | Window bar |
| `//sc props` | Properties line |
| `//sc burst` | Burst elements and the post-skillchain burst window |
| `//sc weapon` | Weapon skills in the closer list |
| `//sc spell` | SCH Immanence elements / BLU spells in the closer list (SCH and BLU only) |
| `//sc pet` | Pet moves in the closer list (BST and SMN only) |
| `//sc aeonic` | Assume other players' aeonic weapons are active (affects Lv.4 detection) |

---

## 6. How the automation works

Roughly ten times a second, SkillchainsPlus checks whether it **can act**:

- you're **engaged**
- your target is **in weapon skill range** (21 yalms in ranged mode)
- you aren't **asleep, petrified, stunned, charmed, terrorized, amnesic or impaired**
- in buddy mode, it's **your turn** ([section 11](#11-buddy-mode-party-turn-taking))
- you aren't in the middle of an autonuke

If it can, it does one of the following, depending on the state of your target.

### No skillchain on the mob → open one

With `auto` on (and `close` off):

1. **Starter mode:** if this is the first weapon skill on this target, use `starterws`.
2. **Over 2000 TP:** use `tpws` if you've set one.
3. **1000+ TP:** use `defaultws`.
4. **Under 1000 TP on BST/SMN:** use a pet move from `petws`.

### Window open → close it

The addon first builds the closer list (what you see on the display), then picks one:

1. **Light/Dark filter:** in `light` or `dark` mode, only closers that build toward that side are considered.
2. **Melee/Ranged filter:** in `ranged` mode only ranged weapon skills are considered; in `melee` mode only melee ones.
3. **Prefer / Strict:** if a weapon skill from `preferws` closes, use it (checked in list order). In `strict` mode, if none of them close, it won't close at all.
4. **Endless:** use a Lv.1 or Lv.2 closer if there is one, so the chain keeps going.
5. **Ultimate:** only close if the result is Lv.4.
6. Otherwise use the **highest-level closer**, with one exception: if the best option would end the chain at Lv.4 and another closer exists, it uses the other one to keep going.

It waits for the red **Wait** phase to finish, then uses the closer as soon as you have 1000 TP.

If nothing can close and you aren't in `close` mode, it opens a fresh chain instead.

### Skillchain just went off → open the next one

In `auto` mode (and not `mb` mode), it opens a new chain straight away during the burst window.

### Aftermath (AM3)

With `am` on and **no Aftermath Lv.3**, it saves TP and only uses `amws` at 3000 TP. Once AM3 is up, everything works as normal again.

---

## 7. Modes reference

Every mode is a toggle: run the command again to turn it off. Run `//sc status` to list the modes that are on.

### Main modes

| Command | What it does | Also switches off |
|---|---|---|
| `//sc auto` | Opens and closes skillchains ([section 6](#6-how-the-automation-works)) | spam |
| `//sc spam` | Uses `spamws` every time you have 1000 TP. No chain logic | auto, open, close |
| `//sc cleave` | Spam mode with `cleavews` (AoE). Turns spam on | auto, open, close |
| `//sc autonuke` | Casts magic bursts ([section 9](#9-magic-bursts-autonuke)) | — |

### Modifiers for auto

| Command | Effect |
|---|---|
| `//sc open` | Only opens chains. Never closes |
| `//sc close` | Only closes. Never opens (good when someone else always opens) |
| `//sc mb` | At step 2 and later, waits until the **last 1.5 s** of the window to close, so mages have time to burst. Doesn't open a new chain during the burst window |
| `//sc prefer` | Close with `preferws` when one works, otherwise normal |
| `//sc strict` | Close **only** with `preferws` |
| `//sc endless` | Prefer Lv.1–2 closers so the chain continues |
| `//sc ultimate` | Only close into Lv.4 |
| `//sc starter` | First weapon skill on each new target is `starterws` |
| `//sc light` / `//sc dark` | Only build Light-side / Dark-side chains (turning one on turns the other off) |
| `//sc melee` / `//sc ranged` | Only melee / only ranged weapon skills (turning one on turns the other off) |
| `//sc am` | Keep Aftermath Lv.3 up with `amws` |
| `//sc buddy` | Take turns with the party ([section 11](#11-buddy-mode-party-turn-taking)) |
| `//sc chaff` | BLU Chain Affinity ([section 10](#10-blue-mage-chain-affinity)) |

### Modifiers for spam

| Command | Effect |
|---|---|
| `//sc whilecasting` | Only weapon skill when the mob **starts casting** (for interrupting). Turns spam on |
| `//sc whilereadies` | Only weapon skill when the mob **readies a TP move**. Turns spam on |
| `//sc starter` | First weapon skill on each target is `starterws`, then spam |
| `//sc am` | Same Aftermath behaviour as above |

### Combos

| Command | Turns on |
|---|---|
| `//sc party` | buddy + auto |
| `//sc partyam` | buddy + auto + am |
| `//sc partymb` | buddy + auto + mb |

### Other

| Command | Effect |
|---|---|
| `//sc innin` / `//sc yonin` | Turn to stay behind / in front of the mob ([section 13](#13-innin-and-yonin-facing)) |
| `//sc ongo` | Autonuke only bursts Earth-side chains, with earth spells |
| `//sc ignore <name>` / `//sc watch <name>` | Leave a player out of buddy mode / put them back in |
| `//sc setup` | Open or close the setup window ([section 8](#8-your-job-configuration-file)) |
| `//sc reload` | Reload the addon (clears all modes) |
| `//sc keepmodes` | Toggle whether modes stay on when you zone (on by default) |
| `//sc import` | Rebuild your job setup file from your old `<YourCharacter>.lua` |
| `//sc help` | Command list in chat |

---

## 8. Your job configuration file

`Windower\addons\SkillchainsPlus\data\<YourCharacter>_jobs.lua` holds one section per job:

```lua
        THF = {
            defaultws  = {"Ruthless Stroke", "Rudra's Storm", "Savage Blade"},
            tpws       = {},
            spamws     = {"Ruthless Stroke", "Rudra's Storm", "Savage Blade"},
            cleavews   = {},
            starterws  = {"Rudra's Storm"},
            preferws   = {"Ruthless Stroke", "Rudra's Storm"},
            chainaffws = {},
            petws      = {},
            amws       = "Mandalic Stab",
            fastcast   = 0,
        },
```

SkillchainsPlus writes this file itself. The easiest way to change it is the setup window (below); you can also edit it by hand in any text editor.

### The setup window

Type `//sc setup` to open it. Drag the title bar to move it, `?` shows or hides the instructions, `X` closes it.

**Job Setup tab**

- **Pick a job** with `<` and `>`, or click **My job** for the job you're on now. You can set up any job from any job.
- **Left:** the weapon skills you have on that job, grouped by weapon type, with their skillchain properties in short form (e.g. `Liq Imp Frg`). Scroll with the mouse wheel. On BLU there's also a **Blue Magic** list, and on BST/SMN a **Pet moves** list.
- **Right:** that job's lists — Opener, Opener 2000+ TP, Preferred closers, Spam, Cleave (AoE), Starter, Aftermath Lv.3, plus Chain Affinity on BLU and Pet moves on BST/SMN.
- **To add:** click a weapon skill on the left (it turns gold), then click a list. Click more lists to add the same one elsewhere. Right-click anywhere or click it again to put it down.
- **To remove:** click a weapon skill in a list.
- **To change the order:** right-click a weapon skill in a list to move it one place earlier. Order matters: the first one you can use wins.
- **Skillchain combos:** hover any weapon skill on the left. The bottom of the window lists every skillchain it makes with your other weapon skills — what it makes when used **first**, and what it makes when used **second** — highest level first. It's the quickest way to choose an opener and preferred closers that actually chain.

Changes save immediately and take effect straight away if you're on that job.

**Where the weapon skills come from:** the game only tells the addon about the weapon skills of the weapon in your hand. SkillchainsPlus remembers every one it sees, per job, so equip each weapon you use once on a job and they'll all appear. Weapon skills already in your lists always show.

**Planner tab**

For planning chains with any weapon skills in the game, including ones you don't have yet.

- **Build a chain:** three columns, one per step. In each, pick a weapon type with `<` and `>`, then click a weapon skill. Columns 2 and 3 show what every weapon skill of that type would make after the step before, best first (`-` means it wouldn't chain). The bar at the bottom shows the whole chain, e.g. *Ruthless Stroke > Savage Blade = Lv.2 Fusion > …*.
- **Find weapon skills:** click the skillchain you want (Light, Darkness, Fusion, Fragmentation…), then pick the weapon type for weapon 1 and weapon 2. Every combination that makes it is listed. **Add weapon 3** looks for three-step chains that *end* in it instead (the middle skillchain is shown). Weapon skills you have on your current job are listed first, in white.

Scroll any list with the mouse wheel.

**Session tab**

Every mode from [section 7](#7-modes-reference) as a button (green = on), the magic burst elements for autonuke, and **Keep modes on zone**. Clicking a button does the same as typing its `//sc` command. Hover a button and the box at the bottom explains what it does.

> **Upgrading from an older version?** Earlier versions used a hand-written `<YourCharacter>.lua` in the addon folder. The first time this version loads, it converts that file into `data\<YourCharacter>_jobs.lua` automatically and leaves the old file untouched. If you later change the old file and want those changes, run `//sc import` (your current job file is saved as `data\<YourCharacter>_jobs.backup.lua` first).

### What each setting is for

| Setting | Used for | Type |
|---|---|---|
| `defaultws` | Opening a chain | list |
| `tpws` | Opening a chain when TP is over 2000 | list |
| `spamws` | Spam mode | list |
| `cleavews` | Cleave mode (AoE) | list |
| `starterws` | First weapon skill on each target (starter mode) | list |
| `preferws` | Preferred closers (prefer / strict mode), in priority order | list |
| `amws` | Keeping Aftermath Lv.3 up | one name (a string, not a list) |
| `chainaffws` | BLU only: spells to use with Chain Affinity | list |
| `petws` | BST/SMN only: pet moves to open with | list |

### How lists work

For every list except `preferws`, the addon uses **the first weapon skill you can use right now**. Weapon skills you don't have with your current weapon are skipped. So you can list one per weapon type, and swapping from a dagger to a sword just works:

```lua
defaultws = {'Rudra\'s Storm', 'Savage Blade', 'Judgment'}   -- dagger, sword, club
```

`preferws` works differently: the first one in the list **that closes the current chain** wins.

An empty list `{}` means "nothing". For example, `tpws = {}` just means you always open with `defaultws`.

### Melee vs. ranged

Weapon skills like Last Stand, Jishnu's Radiance, Leaden Salute, Sarv and Terminus are ranged. In normal mode, ranged weapon skills in your lists are **skipped**. Turn on `//sc ranged` to use them; ranged mode then uses **only** ranged weapon skills.

### Writing names

- Names must match the game exactly, including capitals and punctuation.
- Put each name in double quotes, like the file already does: `"Rudra's Storm"`. Apostrophes then need no special handling.
- Separate entries with commas.

### Other settings in the file

| Setting | What it does |
|---|---|
| `fastcast` | *(per job)* Seconds to wait before an autonuke goes off, for gear swaps. Default `0.80` on BLM/NIN/SCH, `0` otherwise |
| `bursttime` *(in `general`)* | How close to the end of the window `mb` mode closes, in seconds. Default `1.5` |
| `tagdelay` *(in `general`)* | Buddy mode: how long you wait after your turn comes up before acting. Default `0.5` |
| `interval` *(in `general`)* | How often automation runs, in seconds. Raise it a little if your PC struggles. Default `0.1` |
| `bstrecast` / `smnrecast` *(in `general`)* | Ready / Blood Pact recast used for pet timing |
| `nukeswap` | *(per job)* A command sent just before every autonuke, e.g. a GearSwap command ([section 9](#9-magic-bursts-autonuke)) |

### Applying changes

Save the file, then run `//sc reload` in game. Note that reloading turns every mode off.

If the file has a typo Lua can't read, SkillchainsPlus says so in chat when it loads. Fix the line it names, or delete the file and reload to rebuild it from your old `<YourCharacter>.lua` (or the defaults).

---

## 9. Magic bursts (autonuke)

`//sc autonuke` casts a burst spell during the burst window after each skillchain (step 2 and later), once the window has more than 1.5 seconds left.

**Which spell:** the addon picks a spell that matches the skillchain's elements, starting from your **highest tier that's off recast**, for your main job:

| Job | Spells |
|---|---|
| BLM | Tier VI down, -ja and Comet where they fit |
| SCH, GEO, RDM | Tier V down |
| WHM | Holy / Holy II for Light-side bursts, Aspir for Dark |
| NIN | Elemental ninjutsu (San / Ni / Ichi) |

### Element toggles

Turn an element off if the mob absorbs it, or back on afterwards:

`//sc fire` · `//sc ice` · `//sc wind` · `//sc earth` · `//sc thunder` · `//sc water` · `//sc lightness` · `//sc darkness`

A disabled element is never cast. On multi-element skillchains (like Light) another valid element is used instead.

### Ongo mode

`//sc ongo` limits autonuke to Earth-side chains (Scission, Gravitation, Darkness, Umbra) with earth spells (Stone / Doton). It's meant for fights where only earth works.

### Gear swap hook

Set `nukeswap` in your job setup file to send a command right before each burst. The addon sends it with `input`, so write it the way you'd type it in chat:

```lua
        BLM = {
            ...
            nukeswap   = "//gs c set MagicBurst on",   -- example: use your own GearSwap command
        },
```

`fastcast` then sets how many seconds to wait before casting.

---

## 10. Blue Mage: Chain Affinity

1. In the `BLU` section of your job setup file, list the physical spells you use with Chain Affinity:
   ```lua
   chainaffws = {"Vertical Cleave", "Tail Slap", "Thrashing Assault", "Sinker Drill"},
   ```
2. Set those spells on your BLU.
3. Turn on `//sc auto` and `//sc chaff`.

When a window opens and Chain Affinity is ready, the addon picks **the set spell that closes the highest-level skillchain**, uses Chain Affinity, then casts it. If none of your spells would close, it falls back to a closing weapon skill. It never casts one of these spells without Chain Affinity.

**Checking your setup:**

| Command | Shows |
|---|---|
| `//sc chaffdebug` | Chain Affinity recast, and which `chainaffws` spells are set and their properties |
| `//sc chaffcoverage` | Which skillchain properties your set spells cover |

---

## 11. Buddy mode (party turn-taking)

`//sc buddy` (or `//sc party`) stops everyone weapon skilling at once. Before acting, your character checks the party: if another **engaged** member has **more TP than you** (and at least 1000), you wait. When you're the highest, you wait `tagdelay` seconds and then go.

- **Leaving people out:** `//sc ignore <name>` removes a player from the comparison (for example a healer who never weapon skills). `//sc watch <name>` puts them back.
- **Between your own characters:** with buddy mode on, your characters on the **same PC** tell each other when Aftermath wears off or a debuff stops them from weapon skilling. The others skip them until they're able again.

---

## 12. Pet jobs (BST / SMN)

- List pet moves in `petws`. Below 1000 TP the addon opens with them, and in auto mode it can close with a pet move if one works.
- **BST:** it uses Ready when you have enough charges for the move (`bstrecast` sets the charge timer).
- **SMN:** it uses Blood Pacts when Blood Pact: Rage is off recast.
- `//sc pet` shows or hides pet moves in the closer list.

---

## 13. Innin and Yonin facing

- `//sc innin` keeps turning you to stay **behind** the mob, for Innin or other from-behind bonuses.
- `//sc yonin` keeps you **in front**.

These only work while you're engaged and in range. They turn you by holding the numpad turn keys, so turn them off if you're moving manually.

---

## 14. Macros

Put these in an in-game macro to trigger the addon by hand:

| Macro line | Does |
|---|---|
| `/console sc autoskill` | Uses the current best closer, or your opener if nothing closes |
| `/console sc autoburst` | Casts the magic burst for the current skillchain |
| `/console sc spamskill` | Uses your `spamws` once |

> ⚠️ **Use macros at your own risk.** In-game macros are saved to Square Enix's servers, not just your PC. Using third-party tools like Windower and its addons is against FFXI's Terms of Service and can lead to action against your account. A saved macro containing `/console sc ...` lines is a stored record that you're using one. If you'd rather not leave that trail, type the commands in chat or bind them in a Windower script or keybind (e.g. `bind` in `Windower\scripts\init.txt`) instead, since those stay on your PC.

---

## 15. Example setups

**Solo melee:** `//sc auto`. Opens with `defaultws`, closes with whatever works best.

**Party with a mage bursting:** `//sc partymb`. Takes turns, and holds closes until late in the window so the mage can burst.

**You always close, someone else opens:** `//sc auto` + `//sc close`.

**Just weapon skill on cooldown:** `//sc spam`, with your weapon skill as the first entry in `spamws`.

**Keep AM3 up and spam:** `//sc spam` + `//sc am`, with `amws` set to your mythic weapon skill.

**BLU:** `//sc auto` + `//sc chaff`, with `chainaffws` filled in.

**BLM burst bot:** `//sc autonuke`. Add `//sc auto` if you also melee.

**Interrupt casters:** `//sc whilecasting`.

---

## 16. Troubleshooting

**Nothing happens with auto or spam on.**
- Did you reload, log in, or turn off `keepmodes` and zone? Those turn modes off. Check with `//sc status`.
- Are you engaged, within range, and at 1000+ TP?
- In buddy mode, is someone else ahead of you on TP?

**It never uses a particular weapon skill.**
- Check the spelling against the game (and the apostrophes).
- Lists use the first weapon skill you can use, so an earlier entry may be winning.
- Ranged weapon skills only work in `//sc ranged`, and melee ones only outside it.
- Are you in `light`, `dark`, `prefer`, `strict`, `endless` or `ultimate` mode? Each one limits the choice.

**The display doesn't show.**
- It only shows while there's a skillchain on your target, unless a box is on.
- Check the per-job toggles (`//sc step`, `timer`, `props`, `burst`) haven't been turned off.
- If it's off screen, use `//sc move` to find it and drag it back.

**My config changes didn't take effect.** Save the file and run `//sc reload`.

**Autonuke doesn't cast.** Is your main job one with burst spells (BLM, SCH, GEO, RDM, WHM, NIN)? Is the element disabled? Are the spells on recast?

**Chain Affinity isn't used.** Run `//sc chaffdebug` to see whether your spells are set and Chain Affinity is ready.

**Lua errors in chat.** Note the file and line number shown in the error and report it along with what you were doing.

---

## 17. Files reference

| File | What it is |
|---|---|
| `SkillchainsPlus.lua` | The addon: skillchain tracking, automation and commands |
| `display.lua` | The on-screen display |
| `jobs.lua` | Reads and writes your job setup file |
| `setup.lua` | The setup window |
| `linkui.lua` | Shared window toolkit (same as MacroBuilder, bluGuide and Forge) |
| `nukes.lua` | Magic burst spell selection and element toggles |
| `skills.lua` | Skillchain properties of every weapon skill, spell and pet move |
| `images\` | Bar textures |
| `data\auto.lua` | Default weapon skills for new characters |
| `data\settings.xml` | Display settings, saved per character |
| `data\<YourCharacter>_jobs.lua` | Your job setup. Yours to edit |
| `<YourCharacter>.lua` | Old-style setup from earlier versions. Only read when converting |

---

*SkillchainsPlus — originally SkillChains by Ivaar, automation by Cypan, maintained by Linktri @ Asura.*
