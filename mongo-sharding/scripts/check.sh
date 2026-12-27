#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

echo -n "Всего документов (mongos_router): "
docker compose exec -T mongos_router mongosh --port 27020 --quiet \
  --eval 'db.getSiblingDB("somedb").helloDoc.countDocuments()'

echo -n "shard1: "
docker compose exec -T shard1 mongosh --port 27018 --quiet \
  --eval 'db.getSiblingDB("somedb").helloDoc.countDocuments()'

echo -n "shard2: "
docker compose exec -T shard2 mongosh --port 27019 --quiet \
  --eval 'db.getSiblingDB("somedb").helloDoc.countDocuments()'
