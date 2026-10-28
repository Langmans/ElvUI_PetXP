-- English strings, also the fallback for every other client language. Each says where it appears.
local L = LibStub("AceLocale-3.0"):NewLocale("ElvUI_PetXP", "enUS", true)

-- stylua: ignore start

-- ElvUI's options: the plugin's page in the side bar, its text and its switches.
L.OPTIONS = "Pet XP"
L.OPTIONS_DESC = "Adds the pet's name, loyalty and level to ElvUI's Pet Experience bar. Its size, text format and colour are on ElvUI's own page: DataBars > Pet Experience."
L.PET_INFO = "Pet name, loyalty and level"
L.PET_INFO_DESC = "Show the pet's name, loyalty and level before the bar's text."
L.HIDE_AT_PLAYER_LEVEL = "Hide at your level"
L.HIDE_AT_PLAYER_LEVEL_DESC = "A pet at your level gains no experience until you level, so the bar hides until then."
L.CLICK_OPENS_PET = "Click opens the pet page"
L.CLICK_OPENS_PET_DESC = "Left-click the bar to open or close the pet page of the character window."
-- The bar and its tooltip: the pet's name when the client hides it, its level (%d), its loyalty.
L.PET = "Pet"
L.LEVEL = "Level %d"
L.LOYALTY = "Loyalty"

-- stylua: ignore end
