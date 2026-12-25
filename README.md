# ElvUI Pet XP

An ElvUI plugin for hunters. ElvUI already has a Pet Experience bar on the clients
where pets gain experience (Classic Era and Season of Discovery, Burning Crusade,
Wrath, WoW: Forever); this plugin adds to that bar instead of making another.

> [!NOTE]
> **Inspiration:** my EUI-PetXP, a pet experience bar for EllesmereUI. This brings the same to
> ElvUI, on the bar ElvUI already has.

What it adds:

- **The pet's name, loyalty and level** before the bar's text:
  `Shadow, Unruly, 10: 72 - 3% (1.8K)`. The loyalty name is coloured by its rank, from
  green at Rebellious to purple at Best Friend.
- **Hidden while the pet is at your level.** A pet at your level gains no
  experience until you level; ElvUI itself only hides the bar at the maximum
  level.
- **The tooltip** also gives the pet's name, level and loyalty.
- **A left click** opens the pet page of the character window, or closes it.

![ElvUI's Pet Experience bar on its own and with the plugin: the pet's name, loyalty and level before ElvUI's text, the pet's lines in the tooltip, the bar hidden while the pet is at your level, and the six loyalty colours.](media/petxp.svg)

Each is a switch on the plugin's own page in ElvUI's options (`/ec`, Pet XP among
the plugins in the side bar). Everything else about the bar (size, text format,
colour, mover) stays ElvUI's own, under DataBars > Pet Experience.

It loads on every client ElvUI runs on. Where ElvUI has no Pet Experience bar
(retail, Mists of Pandaria, or a character that is not a hunter) it does nothing.

## Options

![The options of Pet XP: Pet name, loyalty and level; Hide at your level; Click opens the pet page](media/options.svg)

## How it works

- `Bar.lua` is the plugin's ElvUI module. After ElvUI's DataBars module made the bar,
  it hooks `DB:PetExperienceBar_Update` (AceHook's SecureHook) and puts the pet's
  info before the text ElvUI just set; it wraps the bar's `ShouldHide`, which ElvUI
  asks on every update; it hooks the bar holder's `OnEnter` and `OnMouseDown`. It
  asks for another update on `UNIT_LEVEL`, `UNIT_NAME_UPDATE` and
  `UNIT_PET_TRAINING_POINTS`, each only where the client knows the event
  (`C_EventUtils.IsEventValid`).
- The settings live in ElvUI's profile beside the bar's own
  (`E.db.databars.petExperience.petInfo`, `hideAtPlayerLevel`, `clickOpensPet`),
  with their defaults added to ElvUI's `P`. `Options.lua` adds the plugin's page
  to ElvUI's options (`E.Options.args.ElvUI_PetXP`, which ElvUI lists among the
  plugins); a switch updates the bar at once.
- `Pet.lua` reads the pet. Every value goes through a check first, since a client
  may hide one (`issecretvalue`). The classic clients give loyalty as one text from
  their PetLoyalty table, `(Loyalty Level 2) Unruly`; a name in brackets,
  `Loyalty Level 2 (Unruly)`, is read too; WoW: Forever gives the bare name
  (`C_PetInfo.GetPetLoyalty`). Without a number the rank comes from
  the training points, which total pet level × (rank − 1).
- `Click.lua`: the classic clients have a Pet tab (`ToggleCharacter("PetPaperDollFrame")`);
  WoW: Forever's character window is built like retail's, with the pet as a pane in
  the paper doll's side bar (`PaperDollFrame_SetSidebar`).
- `Debug.lua`: with _DebugLog installed, logs whether the bar and the pet page were
  found, in a tab of its own under `/dl`.

## Development

Tests and checks run with Lua 5.1 from the repository root:

```
lua tests/check.lua           StyLua, WoW Lua LS, then the tests with coverage
lua tests/check.lua test      the tests only
lua tests/check.lua format    formats all Lua with StyLua
```

`tests/setup-lua.ps1` installs Lua, LuaRocks, the test rocks and StyLua into `.lua\`
on Windows. `tests/wow.lua` simulates the client and the part of ElvUI the plugin
touches. Every line must be covered and every symbol typed; the types for ElvUI are
in `annotations/`.

Releases: push a version tag; the Release workflow runs the checks, packages the
addon and uploads it.

## License

MIT
