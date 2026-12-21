local addonName = ...
local prefix = "|cffffd36bEZ Player Rankings|r  "
local ratings

local labels = { "Bad", "Poor", "Neutral", "Good", "Excellent" }
local colors = { "ff6565", "ffa45e", "ffdb72", "96df75", "46e5a2" }
local star = "|A:auctionhouse-icon-favorite:12:13|a"
local emptyStar = "|A:auctionhouse-icon-favorite-off:12:13|a"
local badges, choices = {}, {}
for score, label in ipairs(labels) do
    local color = "|cff" .. colors[score]
    badges[score] = color .. score .. "|r" .. star
    choices[score] = star:rep(score) .. emptyStar:rep(5 - score) .. "  " .. color .. label .. "|r"
end

-- Forever uses two-part character names. Keep the surname even when a
-- hyperlink uses a hyphen in place of the space.
local function fullName(value, surname)
    if not canaccessallvalues(value, surname) or type(value) ~= "string" then return end
    if value == "" or value == UNKNOWNOBJECT then return end
    if surname and surname ~= "" and not value:find(" ", 1, true) then
        if type(surname) ~= "string" or surname == UNKNOWNOBJECT then return end
        value = value .. " " .. surname
    end
    if value:find("[|:%c]") then return end
    local name = value:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
    if not name:find(" ", 1, true) then
        name = name:gsub("^([^-]+)%-([^-]+)$", "%1 %2")
    end
    if name ~= "" then return name end
end

-- Chat links can identify a player by name alone. Compare the same full
-- name key used by the account-wide ratings, including the surname.
local function isOtherPlayer(key)
    local me = fullName(UnitNameUnmodified("player"))
    return me and key ~= strlower(me)
end

local function badgeFor(value, surname)
    local name = fullName(value, surname)
    if not name then return end
    local key = strlower(name)
    local badge = badges[ratings[key]]
    if badge and isOtherPlayer(key) then return badge end
end

-- Use the tooltip's own identity so a fast mouse move cannot mix up players.
-- The client rebuilds the lines before each post-call and shows them after it.
local function showRating(tooltip, data)
    if tooltip ~= GameTooltip or tooltip:IsForbidden() or not next(ratings) then return end
    if not canaccessvalue(data) or type(data) ~= "table" or (issecrettable and issecrettable(data)) then return end
    local guid = data.guid
    if not canaccessvalue(guid) or type(guid) ~= "string" or not guid:match("^Player%-") then return end

    local unit = UnitTokenFromGUID(guid)
    if not canaccessvalue(unit) then return end
    local first, surname
    if unit then
        first, surname = UnitNameUnmodified(unit)
    else
        -- Some unit frames supply only a GUID.
        first, surname = select(6, GetPlayerInfoByGUID(guid))
    end
    local badge = badgeFor(first, surname)
    if badge then tooltip:AddLine(badge) end
end

local playerChat = {}
for _, kind in ipairs({
    "SAY", "YELL", "CHANNEL", "GUILD", "OFFICER", "WHISPER", "WHISPER_INFORM",
    "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING",
    "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER", "EMOTE", "TEXT_EMOTE",
    "AFK", "DND", "ACHIEVEMENT", "GUILD_ACHIEVEMENT", "GUILD_ITEM_LOOTED",
    "COMMUNITIES_CHANNEL",
}) do
    playerChat["CHAT_MSG_" .. kind] = true
end

-- This filter sees the class-colored label and the original event arguments.
-- Only return a new label. Blizzard still builds the link from the raw sender.
local function decorate(event, display, _, sender, ...)
    if not canaccessallvalues(event, display) or not playerChat[event] or type(display) ~= "string" then return end
    if event == "CHAT_MSG_GUILD" then
        local discord = select(13, ...) -- argument 15 to GetDecoratedSenderName
        if not canaccessvalue(discord) then return end
        if discord and (not canaccessvalue(discord.userID) or (discord.userID and discord.userID ~= 0)) then return end
    elseif event == "CHAT_MSG_COMMUNITIES_CHANNEL" then
        local account = select(11, ...) -- Battle.net sender ID
        if not canaccessvalue(account) or (account and account ~= 0) then return end
    end
    local badge = badgeFor(sender)
    if badge then return display .. " " .. badge end
end

local function addRatingMenu(root, name)
    if not name then return end
    local key = strlower(name)
    if not isOtherPlayer(key) then return end
    local current = badges[ratings[key]]
    local menu = root:CreateButton(current and ("Rate player  " .. current) or "Rate player")
    local function selected(score)
        return ratings[key] == score
    end
    local function save(score)
        ratings[key] = score
        local result = score and (name .. "  " .. badges[score]) or ("Cleared rating for " .. name)
        DEFAULT_CHAT_FRAME:AddMessage(prefix .. result)
        return MenuResponse.CloseAll
    end
    for score, choice in ipairs(choices) do
        menu:CreateRadio(choice, selected, save, score)
    end
    menu:CreateDivider()
    menu:CreateButton("Clear rating", function() return save(nil) end):SetEnabled(current ~= nil)
end

local function rateChat(_, root, context)
    -- The friends list and some addons also use FRIEND for non-chat rows.
    if not context or not canaccessallvalues(context.chatFrame, context.ownerFrame, context.lineID) then return end
    if context.ownerFrame ~= context.chatFrame or not (context.chatFrame or context.lineID) then return end
    addRatingMenu(root, fullName(context.chatTarget))
end

local function rateUnit(_, root, context)
    if not context or not canaccessvalue(context.unit) or not context.unit then return end
    local player = UnitIsPlayer(context.unit)
    if not canaccessvalue(player) or not player then return end
    local isMe = UnitIsUnit(context.unit, "player")
    if not canaccessvalue(isMe) or isMe then return end
    -- Forever captures both parts from UnitNameUnmodified when the menu opens.
    -- Keep that identity even if "target" or a group slot changes before selection.
    addRatingMenu(root, fullName(context.name, context.surname))
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, loaded)
    if loaded ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")
    if type(ChatStarsDB) ~= "table" then ChatStarsDB = {} end
    if type(ChatStarsDB.ratings) ~= "table" then ChatStarsDB.ratings = {} end
    ratings = ChatStarsDB.ratings
    Menu.ModifyMenu("MENU_UNIT_FRIEND", rateChat)
    for _, kind in ipairs({
        "PLAYER", "ENEMY_PLAYER", "PARTY", "RAID_PLAYER", "RAID",
        "TARGET", "FOCUS", "ARENAENEMY",
    }) do
        Menu.ModifyMenu("MENU_UNIT_" .. kind, rateUnit)
    end
    ChatFrameUtil.AddSenderNameFilter(decorate)
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, showRating)

    SLASH_EZPLAYERRANKINGS1 = "/ezpr"
    SLASH_EZPLAYERRANKINGS2 = "/chatstars"
    SlashCmdList.EZPLAYERRANKINGS = function()
        DEFAULT_CHAT_FRAME:AddMessage(prefix .. "Right-click a chat name or player frame and choose Rate player.")
        DEFAULT_CHAT_FRAME:AddMessage("Bad  " .. table.concat(badges, "   ") .. "  Excellent")
    end
end)
