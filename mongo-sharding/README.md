# mongo-sharding

Задание 2. MongoDB с двумя шардами

Сервисы:
- `configSrv` config server, порт 27017
- `shard1` порт 27018, `shard2` порт 27019
- `mongos_router` роутер, порт 27020. Приложение ходит в него
- `pymongo_api` приложение на 8080

## Запуск

```shell
cd mongo-sharding
docker compose up -d
./scripts/mongo-init.sh
```

Скрипт делает так:
1. Поднимает replica set у config server
   ```js
   rs.initiate({ _id: "config_server", configsvr: true, members: [{ _id: 0, host: "configSrv:27017" }] })
   ```
2. Поднимает replica set у каждого шарда (по одной ноде)
   ```js
   rs.initiate({ _id: "shard1", members: [{ _id: 0, host: "shard1:27018" }] })
   rs.initiate({ _id: "shard2", members: [{ _id: 0, host: "shard2:27019" }] })
   ```
3. На роутере добавляет шарды и включает шардирование
   ```js
   sh.addShard("shard1/shard1:27018")
   sh.addShard("shard2/shard2:27019")
   sh.enableSharding("somedb")
   sh.shardCollection("somedb.helloDoc", { name: "hashed" })
   ```
4. Заливает 1000 документов в `somedb.helloDoc`
5. Показывает сколько документов всего и в каждом шарде

Скрипт можно запускать повторно

## Проверка

```shell
./scripts/check.sh
```

```text
Всего документов (mongos_router): 1000
shard1: 492
shard2: 508
```

http://localhost:8080 показывает общее число документов и шарды
