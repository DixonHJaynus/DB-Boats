local CREATE_TABLE = [[
CREATE TABLE IF NOT EXISTS `db_boats` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `identifier` VARCHAR(50) NOT NULL,
  `charid` INT NOT NULL,
  `name` VARCHAR(30) NOT NULL,
  `model` VARCHAR(50) NOT NULL,
  `stored` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `owner` (`identifier`, `charid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
]]

CreateThread(function()
    local ready = false
    for _ = 1, 20 do
        if MySQL and MySQL.query and MySQL.query.await then
            local ok = pcall(function() MySQL.query.await('SELECT 1') end)
            if ok then
                ready = true
                break
            end
        end
        Wait(500)
    end

    if not ready then
        print('[DB-Boats] ERROR: database not available, is oxmysql started?')
        return
    end

    MySQL.query.await(CREATE_TABLE)
    MySQL.update.await('UPDATE `db_boats` SET `stored` = 1')
    print('[DB-Boats] Database ready')
end)