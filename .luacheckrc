-- luacheck-Einstellungen (statische Prüfung in tools/build.sh). Das Spiel läuft mit Lua 5.1.
-- read_globals: WoW-API und fremde Addons, die Ultima liest. Eine neue Funktion des Spiels muss hier eingetragen
-- werden, sonst meldet der Build sie als unbekannt (das fängt Tippfehler in API-Namen ab).
std = "lua51"
max_line_length = false
unused_args = false
exclude_files = { "src/Locale/*.lua" }
-- eigene globale Namen: gespeicherte Daten, Übergabe aus den Daten-Addons, Slash-Befehl
globals = { "UltimaAccountDB", "UltimaCharDB", "UltimaRouteText", "UltimaRouteData", "UltimaChainData", "SlashCmdList",
    "SLASH_ULTIMALEVELING1", "SLASH_ULTIMALEVELING2" }
read_globals = { "UltimaFlightData", "UltimaTravelData", "UltimaWalkData",
    "AcceptQuest", "BreakUpLargeNumbers", "BuyTrainerService", "C_AddOns", "C_ClassTalents", "C_Container",
    "C_DeathInfo", "C_GameRules", "C_PvP", "CanMerchantRepair", "CinematicFrame_CancelCinematic", "GameMovieFinished", "GetCoinTextureString", "GetRepairAllCost", "MovieFrame", "RepairAllItems", "StopCinematic", "C_GossipInfo", "C_Item", "C_Map", "C_NamePlate", "C_QuestLog", "C_Secrets",
    "C_Reputation", "C_SkillInfo", "C_Spell", "C_SpellBook", "C_TaxiMap", "C_Timer", "C_TooltipInfo", "C_Traits", "C_UnitAuras",
    "CompleteQuest", "CreateFrame", "date", "debugprofilestop", "EllesmereUI", "ERR_NEWTAXIPATH",
    "GameFontHighlightSmall", "GameTooltip", "GameTooltip_Hide", "GetActiveTitle", "GetAddOnMetadata",
    "GetAvailableTitle", "GetBindLocation", "GetCVarBool", "geterrorhandler", "GetInstanceInfo",
    "GetFactionInfoByID", "GetItemCooldown", "GetItemCount", "GetItemIcon", "GetItemInfo", "GetLocale", "GetLootSlotInfo",
    "GetMaxPlayerLevel", "GetMoney", "GetSpellCooldown", "PlayerHasToy", "C_ToyBox", "GetInventoryItemID",
    "INVSLOT_LAST_EQUIPPED", "GetNumActiveQuests", "GetNumAvailableQuests", "GetNumGroupMembers",
    "GetNumLootItems", "GetNumQuestChoices", "GetNumSkillLines", "GetNumTrainerServices", "GetPlayerFacing",
    "GetQuestDifficultyColor", "GetQuestGreenRange", "GetQuestID", "GetQuestLogIndexByID", "GetQuestLogQuestText", "GetQuestLogSelection", "SelectQuestLogEntry", "HandleModifiedItemClick", "RegisterStateDriver", "GetQuestReward",
    "GetRealZoneText", "GetSkillLineInfo", "GetSpellInfo", "GetSpellSubtext", "GetSpellTexture",
    "GetSubZoneText", "GetTime", "GetTrainerServiceInfo", "GetUnitSpeed", "GetXPExhaustion", "hooksecurefunc", "BankFrame", "Enum", "GetItemSpell",
    "InCombatLockdown", "IsFalling", "IsFlying", "IsInGroup", "IsInInstance", "IsInRaid", "IsModifiedClick",
    "IsPlayerSpell", "IsQuestCompletable", "IsResting", "issecrettable", "issecretvalue", "IsShiftKeyDown",
    "IsSpellKnown", "IsSwimming", "LibStub", "LootSlot", "NUM_BAG_SLOTS", "NUM_TOTAL_EQUIPPED_BAG_SLOTS",
    "NumTaxiNodes", "Questie", "QuestieLoader", "RETRIEVING_ITEM_INFO", "SelectActiveQuest",
    "SelectAvailableQuest", "STANDARD_TEXT_FONT", "strsplit", "TakeTaxiNode", "TargetFrame", "TaxiNodeGetType",
    "TaxiNodeName", "TooltipUtil", "UIErrorsFrame", "UIParent", "UISpecialFrames", "UnitBuff", "UnitCanAttack", "UnitDebuff",
    "UnitClass", "UnitClassification", "UnitExists", "UnitFactionGroup", "UnitGUID", "UnitInVehicle",
    "UnitIsDead", "UnitIsDeadOrGhost", "UnitIsGhost", "UnitIsPlayer", "UnitLevel", "UnitName", "UnitOnTaxi",
    "UnitRace", "UnitSex", "UnitXP", "UnitXPMax", "WorldFrame",
}
