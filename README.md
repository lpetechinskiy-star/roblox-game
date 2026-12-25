# Lay Bricks («Клади кирпич»)

Этап 1 из 4: кирпичи, стены, дом, деньги, сохранение.

Куда вставлять в Roblox Studio:

| Файл | Тип | Место |
|---|---|---|
| `src/Config.lua` | ModuleScript `Config` | ReplicatedStorage |
| `src/GameServer.server.lua` | Script `GameServer` | ServerScriptService |
| `src/GameGui.client.lua` | LocalScript `GameGui` | StarterPlayer → StarterPlayerScripts |

Настройки: максимум 8 игроков на сервере; Security → Enable Studio Access to API Services (для сохранений).
