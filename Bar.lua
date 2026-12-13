-- The plugin's ElvUI module: it adds to the Pet Experience bar ElvUI makes for a hunter on the
-- clients where pets gain experience (DataBars\PetExperience.lua), and changes nothing else.
--
-- - The text: "<name>, <loyalty>, <level>" before ElvUI's own, after each of ElvUI's updates.
-- - Hiding: ElvUI hides the bar at the maximum level; the plugin also hides it while the pet is
--   at the hunter's level, by wrapping the bar's ShouldHide, which ElvUI asks on every update.
-- - The tooltip: the pet's name, level and loyalty below ElvUI's lines.
-- - A left click opens the pet page (Click.lua).
--
-- Its settings sit in ElvUI's own profile, beside the bar's (E.db.databars.petExperience), so
-- ElvUI's options page for the bar sets them like its own.

local addon, ns = ... ---@type string, ElvUIPetXPNamespace
local E, P = ElvUI[1], ElvUI[4]
local L = LibStub("AceLocale-3.0"):GetLocale("ElvUI_PetXP")
local DB = E:GetModule("DataBars")
local Pet = ns.Pet

P.databars.petExperience.petInfo = true
P.databars.petExperience.hideAtPlayerLevel = true
P.databars.petExperience.clickOpensPet = true

local M = E:NewModule(addon, "AceHook-3.0", "AceEvent-3.0")

---The bar's settings in the current profile.
---@return ElvUIPetXPSettings
function ns.db()
    return DB.db.petExperience
end

---The pet's name, loyalty and level, joined: "Shadow, Unruly, 10".
---@return string
local function PetInfo()
    local text, loyalty, level = Pet.Name(), Pet.LoyaltyText(), Pet.Level()
    if loyalty then text = text .. ", " .. loyalty end
    if level then text = text .. ", " .. level end
    return text
end

---After ElvUI's update: the pet's info before ElvUI's text.
function M:Update()
    local bar = DB.StatusBars.PetExperience --[[@as ElvUIDataBar]]
    if not bar:IsShown() or not ns.db().petInfo then return end
    local own = bar.text:GetText()
    -- A colon, not ElvUI's " - ": its own text goes on with dashes ("72 - 3%").
    bar.text:SetText(own and own ~= "" and (PetInfo() .. ": " .. own) or PetInfo())
end

---Another update when something the text or the hiding depends on changed.
---@param _ string the event
---@param unit string
function M:UnitChanged(_, unit)
    if unit == "pet" or unit == "player" then DB:PetExperienceBar_Update() end
end

---Below ElvUI's tooltip lines: the pet's name and level, and its loyalty.
local function Tooltip()
    if not HasPetUI() then return end
    local level = Pet.Level()
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(Pet.Name(), level and L.LEVEL:format(level) or "")
    local loyalty = Pet.LoyaltyText()
    if loyalty then GameTooltip:AddDoubleLine(L.LOYALTY, loyalty) end
    GameTooltip:Show()
end

function M:Initialize()
    LibStub("LibElvUIPlugin-1.0"):RegisterPlugin(addon, ns.InsertOptions)
    local bar = DB.StatusBars.PetExperience
    -- No bar: not a hunter, or a client where pets gain no experience.
    if not bar then
        ns.Log("start", "Pet Experience bar", "not in ElvUI here")
        return
    end
    ns.Log("start", "Pet Experience bar")

    local shouldHide = bar.ShouldHide
    ---@return boolean
    function bar:ShouldHide()
        return shouldHide(self) or (ns.db().hideAtPlayerLevel and Pet.AtPlayerLevel())
    end
    self:SecureHook(DB, "PetExperienceBar_Update", "Update")
    bar.holder:HookScript("OnEnter", Tooltip)
    bar.holder:HookScript("OnMouseDown", ns.OpenPetPage)
    -- UNIT_LEVEL for either level, UNIT_NAME_UPDATE for a rename, UNIT_PET_TRAINING_POINTS for a
    -- loyalty rise (only the classic clients know it).
    for _, event in ipairs({ "UNIT_LEVEL", "UNIT_NAME_UPDATE", "UNIT_PET_TRAINING_POINTS" }) do
        if C_EventUtils.IsEventValid(event) then self:RegisterEvent(event, "UnitChanged") end
    end
end

E:RegisterModule(M:GetName())
