-- A left click on the bar opens the pet page of the character window, or closes it when it is
-- showing. The classic clients have a Pet tab (PetPaperDollFrame); WoW: Forever's window is built
-- like retail's, where the pet is a pane in the paper doll's side bar (PAPERDOLL_SIDEBARTAB_PET
-- in PAPERDOLL_SIDEBARS). ToggleCharacter toggles the tab itself; the side pane is opened with
-- the paper doll's own PaperDollFrame_SetSidebar.

local _, ns = ... ---@type string, ElvUIPetXPNamespace

---The pet pane's place in the paper doll's side bar; nil on a client without one.
---@return number?
local function PetSidebar()
    local tabs = PAPERDOLL_SIDEBARS ---@type table[]?
    if not tabs then return nil end
    for index, tab in ipairs(tabs) do
        if tab == PAPERDOLL_SIDEBARTAB_PET then return index end
    end
end

---OnMouseDown on the bar.
---@param _ Frame the bar's holder
---@param button string
function ns.OpenPetPage(_, button)
    if button ~= "LeftButton" or not ns.db().clickOpensPet then return end
    if PetPaperDollFrame then
        ToggleCharacter("PetPaperDollFrame")
        return
    end
    local index = PetSidebar()
    if not index then
        ns.Log("click", "pet page", "not on this client")
        return
    end
    local pane = GetPaperDollSideBarFrame(index)
    if pane and pane:IsVisible() then
        HideUIPanel(CharacterFrame)
        return
    end
    ToggleCharacter("PaperDollFrame", true)
    PaperDollFrame_SetSidebar(nil, index)
end
