#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

wait_up() {
  until docker compose exec -T "$1" mongosh --port "$2" --quiet --eval 'db.adminCommand("ping").ok' >/dev/null 2>&1; do
    echo "  жду $1..."; sleep 2
  done
}

wait_primary() {
  docker compose exec -T "$1" mongosh --port "$2" --quiet \
    --eval 'while (!db.hello().isWritablePrimary) { sleep(500) }'
}

echo "== config server"
wait_up configSrv 27017
docker compose exec -T configSrv mongosh --port 27017 --quiet <<'EOF'
try { rs.status().ok } catch (e) { rs.initiate({ _id: "config_server", configsvr: true, members: [{ _id: 0, host: "configSrv:27017" }] }).ok }
EOF
wait_primary configSrv 27017

echo "== shard1: shard1-1, shard1-2, shard1-3"
for n in shard1-1 shard1-2 shard1-3; do wait_up $n 27018; done
docker compose exec -T shard1-1 mongosh --port 27018 --quiet <<'EOF'
try { rs.status().ok } catch (e) { rs.initiate({ _id: "shard1", members: [{ _id: 0, host: "shard1-1:27018" }, { _id: 1, host: "shard1-2:27018" }, { _id: 2, host: "shard1-3:27018" }] }).ok }
EOF
wait_primary shard1-1 27018

echo "== shard2: shard2-1, shard2-2, shard2-3"
for n in shard2-1 shard2-2 shard2-3; do wait_up $n 27019; done
docker compose exec -T shard2-1 mongosh --port 27019 --quiet <<'EOF'
try { rs.status().ok } catch (e) { rs.initiate({ _id: "shard2", members: [{ _id: 0, host: "shard2-1:27019" }, { _id: 1, host: "shard2-2:27019" }, { _id: 2, host: "shard2-3:27019" }] }).ok }
EOF
wait_primary shard2-1 27019

echo "== router: шарды, шардирование и данные"
wait_up mongos_router 27020
docker compose exec -T mongos_router mongosh --port 27020 --quiet <<'EOF'
sh.addShard("shard1/shard1-1:27018,shard1-2:27018,shard1-3:27018").ok
sh.addShard("shard2/shard2-1:27019,shard2-2:27019,shard2-3:27019").ok
sh.enableSharding("somedb").ok
sh.shardCollection("somedb.helloDoc", { name: "hashed" }).ok
db = db.getSiblingDB("somedb")
db.helloDoc.countDocuments() === 0 ? db.helloDoc.insertMany(Array.from({ length: 1000 }, (_, i) => ({ age: i, name: "ly" + i }))).acknowledged : "helloDoc уже заполнена"
EOF

./scripts/check.sh
