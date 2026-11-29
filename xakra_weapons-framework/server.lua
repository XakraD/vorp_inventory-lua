local VORPcore = exports.vorp_core:GetCore()

function NotifyObjective(source, text, time)
    VORPcore.NotifyObjective(source, text, time)
end

function NotifyAvanced(source, title, dict, icon, color, time)
    VORPcore.NotifyAvanced(source, title, dict, icon, color, time)
end

function GetCharacter(source)
    -- .identifier
    -- .charIdentifier
    -- .group
    -- .job
    -- .money
    -- .gold
    -- .firstname
    -- .lastname
    return VORPcore.getUser(source).getUsedCharacter
end

--########################## EXPERIENCE ##########################
-- Type: 'Store' (vorp xp by default) or 'Craft' (gunsmith_exp table by default). Edit these functions to use your own experience system
CreateThread(function()
    if not Config.Exp.Craft then return end

    exports.oxmysql:execute([[
        CREATE TABLE IF NOT EXISTS `gunsmith_exp` (
            `identifier` varchar(50) NOT NULL,
            `charid` int(11) NOT NULL,
            `exp` int(11) DEFAULT (0) NOT NULL,
            CONSTRAINT `FK_gunsmith_exp_characters` FOREIGN KEY (`charid`) REFERENCES `characters` (`charidentifier`) ON DELETE CASCADE ON UPDATE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
end)

function GetExp(source, Type)  -- Type: 'Store' or 'Craft'
    local Character = GetCharacter(source)

    if Type == 'Store' then return Character.xp or 0 end

    local Result = exports.oxmysql:executeSync('SELECT exp FROM gunsmith_exp WHERE charid = ?', { Character.charIdentifier })

    if not Result[1] then
        exports.oxmysql:executeSync('INSERT INTO gunsmith_exp (identifier, charid, exp) VALUES (?, ?, 0)', { Character.identifier, Character.charIdentifier })
    end

    return Result[1] and Result[1].exp or 0
end

function AddExp(source, Type, amount)  -- Type: 'Store' or 'Craft'
    local Character = GetCharacter(source)

    if Type == 'Store' then return Character.addXp(amount) end

    GetExp(source, Type)   -- Creates the row if it does not exist
    exports.oxmysql:executeSync('UPDATE gunsmith_exp SET exp = exp + ? WHERE charid = ?', { amount, Character.charIdentifier })
end

function AddWebhook(title, webhook, description, color, name, logo, footerlogo, avatar)
    VORPcore.AddWebhook(title, webhook, description, color, name, logo, footerlogo, avatar)
end

function removeCurrency(source, currency, amount)
    local Character = GetCharacter(source)
    Character.removeCurrency(currency, amount) -- Remove money 1000 | 0 = money, 1 = gold, 2 = rol
end

function addCurrency(source, currency, amount)
    local Character = GetCharacter(source)
    Character.addCurrency(currency, amount) -- Add money 1000 | 0 = money, 1 = gold, 2 = rol
end

function OpenStorage(source, Id, Name, Capacity)
    if not exports.vorp_inventory:isCustomInventoryRegistered(Id) then
        exports.vorp_inventory:registerInventory({ id = Id, name = Name, limit = Capacity, acceptWeapons = true, shared = true, ignoreItemStackLimit = true, whitelistItems = false, UsePermissions = false, UseBlackList = false, whitelistWeapons = false })
    else
        exports.vorp_inventory:updateCustomInventorySlots(Id, Capacity)
    end

    exports.vorp_inventory:openInventory(source, Id)
end

function getUserInventoryItems(source)
    return exports.vorp_inventory:getUserInventoryItems(source)
end

function getUserInventoryWeapons(source)
    return exports.vorp_inventory:getUserInventoryWeapons(source)
end

function getWeaponComponents(source, weaponId)    -- V1 export is async, read it from the database
    local Result = exports.oxmysql:executeSync('SELECT comps FROM loadout WHERE id = ?', { weaponId })
    local comps = Result[1] and json.decode(Result[1].comps or '[]') or {}
    if comps.nothing then comps = {} end
    return comps
end

function RegisterUsableItem(item, cb)
    exports.vorp_inventory:registerUsableItem(item, function(data)
        -- .source
        -- .data.item.label
        -- .data.item.metadata (breakable weapons)
        -- .data.item.mainid (breakable weapons)
        return cb(data)
    end)
end

function getItemCount(source, callback, item, metadata)
    return exports.vorp_inventory:getItemCount(source, callback, item, metadata)
end

function canCarryItem(source, item, amount, callback)
    return exports.vorp_inventory:canCarryItem(source, item, amount, callback)
end

function canCarryWeapons(source, amount, callback, weaponName)
    return exports.vorp_inventory:canCarryWeapons(source, amount, callback, weaponName)
end

function addItem(source, item, amount, metadata)
    return exports.vorp_inventory:addItem(source, item, amount, metadata)
end

function createWeapon(source, weaponName, ammo, components, comps, callback, weaponId, serial, label, desc)
    exports.vorp_inventory:createWeapon(source, weaponName, ammo, components, comps, callback, weaponId, serial, label, desc)
end

function subItem(source, item, amount, metadata, callback)
    return exports.vorp_inventory:subItem(source, item, amount, metadata, callback)
end

function deleteWeapon(source, weaponId, callback)
    return exports.vorp_inventory:subWeapon(source, weaponId) and exports.vorp_inventory:deleteWeapon(source, weaponId, callback)
end

function CloseInv(source, invId)
    exports.vorp_inventory:closeInventory(source, invId)
end

function getItem(source, item,callback, metadata, percentage)
    return exports.vorp_inventory:getItem(source, item,callback, metadata, percentage)
end

function getItemDB(item, callback)  -- uses
    return exports.vorp_inventory:getItemDB(item, callback)
end

function subItemID(source, id, callback)    -- breakable weapons
    exports.vorp_inventory:subItemID(source, id, callback)
end

function subDurability(source, item, amount)    -- durability (V1 items have no durability, the item is consumed)
    return false
end

function setItemMetadata(source, itemId, metadata, amount, callback)    -- uses
    exports.vorp_inventory:setItemMetadata(source, itemId, metadata, amount, callback)
end

function getUserAmmo(source, itemId, metadata, amount, callback)
    return exports.vorp_inventory:getUserAmmo(source)
end

function addBullets(source, bulletType, amount, callback)
    exports.vorp_inventory:addBullets(source, bulletType, amount, callback)
end

function setWeaponCustomLabel(source, weaponId, label, cb)
    exports.vorp_inventory:setWeaponCustomLabel(weaponId, label, cb)
end

function setWeaponSerialNumber(source, weaponId, serial, cb)
    exports.vorp_inventory:setWeaponSerialNumber(weaponId, serial, cb)
end

function setWeaponCustomDesc(source, weaponId, label, cb)
    exports.vorp_inventory:setWeaponCustomDesc(weaponId, label, cb)
end

RegisterServerEvent('syn_weapons:weaponused')
AddEventHandler('syn_weapons:weaponused', function(data)
    local _source = source

    exports.oxmysql:execute('SELECT * FROM loadout WHERE id = @id ', { ['id'] = data.id }, function(result)
        if result[1] then
            local components = json.decode(result[1].comps or '[]') or {}

            if components.nothing then
                components = {}
            end

            local weaponStatus = { degradation = result[1].conditionlevel, dirt = result[1].dirtlevel, soot = result[1].rustlevel, damage = result[1].mudlevel }

            local Weapon = {
                id = data.id,
                hash = data.hash,
                name = result[1].name,
                label = result[1].custom_label,
                serial = result[1].serial_number,
                desc = result[1].custom_desc,
                comps = components,
            }

            TriggerClientEvent('xakra_weapons:UseWeapon', _source, Weapon, weaponStatus)
        end
    end)
end)

Updates = {
    Condition = function(source, weaponId, weaponStatus)
        local Parameters = {
            degradation = weaponStatus.degradation,
            dirt = weaponStatus.dirt,
            soot = weaponStatus.soot,
            damage = weaponStatus.damage,
            id = weaponId,
        }

        exports.oxmysql:execute('UPDATE loadout SET conditionlevel = @degradation, dirtlevel = @dirt, rustlevel = @soot, mudlevel = @damage WHERE id = @id', Parameters)
    end,

    Comps = function(source, weaponId, oldComps, newComps)
        local Parameters = {
            comps = json.encode(newComps),
            id = weaponId,
        }
        exports.oxmysql:execute('UPDATE loadout SET comps = @comps WHERE id = @id', Parameters)
    end,
}