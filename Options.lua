-- The plugin's switches, in a box on ElvUI's own options page for the bar (Data Bars > Pet
-- Experience). That page's get and set read and write the bar's settings by the option's key and
-- update the bar, so the box needs neither.

local _, ns = ... ---@type string, ElvUIPetXPNamespace
local E = ElvUI[1]
local L = LibStub("AceLocale-3.0"):GetLocale("ElvUI_PetXP")

---A switch on the page.
---@param order number
---@param key string the locale key of its name; its description is key .. "_DESC"
---@return table
local function Toggle(order, key)
    return { type = "toggle", order = order, width = "full", name = L[key], desc = L[key .. "_DESC"] }
end

---LibElvUIPlugin calls this once ElvUI's options are loaded.
function ns.InsertOptions()
    E.Options.args.databars.args.petExperience.args.petXP = {
        type = "group",
        inline = true,
        order = 100,
        name = L.OPTIONS,
        args = {
            petInfo = Toggle(1, "PET_INFO"),
            hideAtPlayerLevel = Toggle(2, "HIDE_AT_PLAYER_LEVEL"),
            clickOpensPet = Toggle(3, "CLICK_OPENS_PET"),
        },
    }
end
