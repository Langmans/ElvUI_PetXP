-- The plugin's page in ElvUI's options, among the plugins in its side bar like any other: the
-- three switches. They are kept beside the bar's own settings (Bar.lua, ns.db); the bar's size,
-- text format and colour stay on ElvUI's Data Bars > Pet Experience page, which the page names.

local _, ns = ... ---@type string, ElvUIPetXPNamespace
local E = ElvUI[1]
local L = LibStub("AceLocale-3.0"):GetLocale("ElvUI_PetXP")
local DB = E:GetModule("DataBars")

-- The plugin's name in the side bar, in the hunter's class colour.
local TITLE = "|cffaad372%s|r"

---A switch on the page.
---@param order number
---@param key string the locale key of its name; its description is key .. "_DESC"
---@return table
local function Toggle(order, key)
    return { type = "toggle", order = order, width = "full", name = L[key], desc = L[key .. "_DESC"] }
end

---LibElvUIPlugin calls this once ElvUI's options are loaded.
function ns.InsertOptions()
    E.Options.args.ElvUI_PetXP = {
        type = "group",
        name = TITLE:format(L.OPTIONS),
        ---@param info string[] AceConfig's path to the option; its last part is the setting's key
        ---@return boolean
        get = function(info)
            return ns.db()[info[#info]] --[[@as boolean]]
        end,
        ---@param info string[]
        ---@param value boolean
        set = function(info, value)
            ns.db()[info[#info]] = value
            DB:PetExperienceBar_Update()
            DB:UpdateAll()
        end,
        args = {
            desc = { type = "description", order = 0, name = L.OPTIONS_DESC },
            petInfo = Toggle(1, "PET_INFO"),
            hideAtPlayerLevel = Toggle(2, "HIDE_AT_PLAYER_LEVEL"),
            clickOpensPet = Toggle(3, "CLICK_OPENS_PET"),
        },
    }
end
