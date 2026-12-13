---@meta
-- Editor-only types: the parts of ElvUI the plugin touches, as ElvUI's own code defines them
-- (Game\Shared\Modules\DataBars), and the plugin's own tables. Not in the .toc, not in releases.

---ElvUI's global: { E, L, V, P, G }; the plugin uses the engine (E) and the profile defaults (P).
---@class ElvUIGlobal
---@field [1] ElvUIEngine
---@field [4] ElvUIProfileDefaults

---@type ElvUIGlobal
ElvUI = nil

---What a client function may return: a plain value, or one the client hides (issecretvalue).
---@alias GameValue string|number|boolean|table|nil

---@class ElvUIEngine
---@field Options {args: {databars: {args: {petExperience: {args: table<string, table>}}}}}
---@field GetModule fun(self: ElvUIEngine, name: "DataBars"): ElvUIDataBars
---@field NewModule fun(self: ElvUIEngine, name: string, ...: string): ElvUIPetXPModule
---@field RegisterModule fun(self: ElvUIEngine, name: string)

---@class ElvUIProfileDefaults
---@field databars {petExperience: ElvUIPetXPSettings}

---@class ElvUIDataBars
---@field db {petExperience: ElvUIPetXPSettings}
---@field StatusBars {PetExperience: ElvUIDataBar?}
---@field PetExperienceBar_Update fun(self: ElvUIDataBars)
---@field UpdateAll fun(self: ElvUIDataBars) applies every data bar's size, font and look again

---The Pet Experience bar's settings, the plugin's three among them.
---@class ElvUIPetXPSettings
---@field petInfo boolean
---@field hideAtPlayerLevel boolean
---@field clickOpensPet boolean

---A data bar as DataBars:CreateBar makes it.
---@class ElvUIDataBar : StatusBar
---@field text FontString
---@field holder Frame
---@field ShouldHide fun(self: ElvUIDataBar): boolean

---The plugin's module: an ElvUI module with AceHook and AceEvent mixed in.
---@class ElvUIPetXPModule
---@field GetName fun(self: ElvUIPetXPModule): string
---@field SecureHook fun(self: ElvUIPetXPModule, object: table, method: string, handler: string)
---@field RegisterEvent fun(self: ElvUIPetXPModule, event: string, handler: string)

---LibElvUIPlugin-1.0, the one call the plugin makes.
---@class LibElvUIPlugin
---@field RegisterPlugin fun(self: LibElvUIPlugin, name: string, callback: fun())

---_DebugLog's global (a window of log tabs); nil when it is not loaded.
---@class DebugLogApi
---@field DebugLog fun(tab: string, format: string, ...: string) adds a line to the tab, made on first use

---@type DebugLogApi?
DLAPI = nil

---The addon's namespace.
---@class ElvUIPetXPNamespace
---@field Pet ElvUIPetXPPet
---@field db fun(): ElvUIPetXPSettings
---@field OpenPetPage fun(frame: Frame, button: string)
---@field InsertOptions fun()
---@field Log fun(category: string, text: string, problem: string?)

---WoW: Forever's (and retail's) pet pane in the paper doll's side bar, an entry of PAPERDOLL_SIDEBARS.
---@type table
PAPERDOLL_SIDEBARTAB_PET = {}
