-- Checks a new character. The screen uses it to show what is wrong, the server uses it again because nobody has to use the screen.
local DAYS = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }

local function clean(text)
    return (tostring(text or ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', ''))
end

local function badWord(text)
    text = text:lower()
    for _, word in ipairs(Config.badWords) do if text:find(word:lower(), 1, true) then return true end end
    return false
end

local function realDate(birth)
    local y, m, d = birth:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    y, m, d = tonumber(y), tonumber(m), tonumber(d)
    if not y or y < Config.birth.oldest or y > Config.birth.youngest or m < 1 or m > 12 or d < 1 then return false end
    local leap = y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)
    return d <= (m == 2 and leap and 29 or DAYS[m])
end

---@param form { nation: boolean, story: boolean, name: integer } what this framework can save
---@return table? person, string? problem a key of the locales
return function(data, form)
    if type(data) ~= 'table' then return nil, 'error.name' end
    local first, last, nation, birth = clean(data.first), clean(data.last), clean(data.nation), clean(data.birth)
    for _, name in ipairs({ first, last }) do
        if #name < 2 or #name > form.name then return nil, 'error.name' end
        if name:find("[^%a\128-\255 '%.%-]") then return nil, 'error.name' end -- letters of every language, space, ' . -
        if badWord(name) then return nil, 'error.word' end
    end
    if form.nation and (nation == '' or #nation > 50) then return nil, 'error.nation' end
    if not realDate(birth) then return nil, 'error.birth' end
    return { first = first, last = last, nation = nation, birth = birth, gender = tonumber(data.gender) == 1 and 1 or 0,
        story = form.story and clean(data.story):sub(1, 900) or nil }
end
