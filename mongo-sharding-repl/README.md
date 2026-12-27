# mongo-sharding-repl

Задание 3. Два шарда, у каждого шарда три реплики

Сервисы:
- `configSrv` config server, порт 27017
- `shard1-1`, `shard1-2`, `shard1-3` replica set `shard1`, порт 27018
- `shard2-1`, `shard2-2`, `shard2-3` replica set `shard2`, порт 27019
- `mongos_router` роутер, порт 27020
- `pymongo_api` приложение на 8080

## Запуск

```shell
cd mongo-sharding-repl
docker compose up -d
./scripts/mongo-init.sh
```

Скрипт делает так:
1. Поднимает replica set у config server
2. Настраивает репликацию для каждого шарда. Первая нода становится PRIMARY, две другие SECONDARY
   ```js
   rs.initiate({ _id: "shard1", members: [
     { _id: 0, host: "shard1-1:27018" },
     { _id: 1, host: "shard1-2:27018" },
     { _id: 2, host: "shard1-3:27018" } ] })
   ```
   Для `shard2` так же, ноды `shard2-1..3:27019`
3. На роутере добавляет шарды и включает шардирование
   ```js
   sh.addShard("shard1/shard1-1:27018,shard1-2:27018,shard1-3:27018")
   sh.addShard("shard2/shard2-1:27019,shard2-2:27019,shard2-3:27019")
   sh.enableSharding("somedb")
   sh.shardCollection("somedb.helloDoc", { name: "hashed" })
   ```
4. Заливает 1000 документов в `somedb.helloDoc`
5. Показывает число документов и реплик

Скрипт можно запускать повторно

## Проверка

```shell
./scripts/check.sh
```

```text
Всего документов (mongos_router): 1000
shard1: документов 492, реплик 3 (shard1-1:27018 PRIMARY, shard1-2:27018 SECONDARY, shard1-3:27018 SECONDARY)
shard2: документов 508, реплик 3 (shard2-1:27019 PRIMARY, shard2-2:27019 SECONDARY, shard2-3:27019 SECONDARY)
```

http://localhost:8080 показывает число документов и шарды с репликами
