# sharding-repl-cache

Задание 4. Два шарда по три реплики и Redis для кеша

Сервисы:
- `configSrv` config server, порт 27017
- `shard1-1`, `shard1-2`, `shard1-3` replica set `shard1`, порт 27018
- `shard2-1`, `shard2-2`, `shard2-3` replica set `shard2`, порт 27019
- `mongos_router` роутер, порт 27020
- `redis` кеш, в приложении `REDIS_URL: "redis://redis:6379"`
- `pymongo_api` приложение на 8080

## Запуск

```shell
cd sharding-repl-cache
docker compose up -d
./scripts/mongo-init.sh
```

Скрипт поднимает replica set у config server и у шардов, добавляет шарды в роутер, шардирует `somedb.helloDoc` по `{ name: "hashed" }` и заливает 1000 документов. Команды по шагам есть в `../mongo-sharding-repl/README.md`

## Проверка

```shell
docker compose ps
./scripts/check.sh
```

```text
Всего документов (mongos_router): 1000
shard1: документов 492, реплик 3 (shard1-1:27018 PRIMARY, shard1-2:27018 SECONDARY, shard1-3:27018 SECONDARY)
shard2: документов 508, реплик 3 (shard2-1:27019 PRIMARY, shard2-2:27019 SECONDARY, shard2-3:27019 SECONDARY)
```

http://localhost:8080 показывает число документов, шарды и `cache_enabled: true`

Кеш на `/helloDoc/users` живет 60 секунд. Первый запрос идет около секунды, следующие быстрее 100 мс

```shell
for i in 1 2 3; do curl -s -o /dev/null -w "%{time_total}s\n" http://localhost:8080/helloDoc/users; done
```
