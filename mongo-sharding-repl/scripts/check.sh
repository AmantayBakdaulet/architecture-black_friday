#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

echo -n "Всего документов (mongos_router): "
docker compose exec -T mongos_router mongosh --port 27020 --quiet \
  --eval 'db.getSiblingDB("somedb").helloDoc.countDocuments()'

for shard in "shard1-1 27018" "shard2-1 27019"; do
  set -- $shard
  docker compose exec -T "$1" mongosh --port "$2" --quiet --eval '
    db.getMongo().setReadPref("primaryPreferred");
    const s = rs.status();
    print(s.set + ": документов " + db.getSiblingDB("somedb").helloDoc.countDocuments()
      + ", реплик " + s.members.length + " (" + s.members.map(m => m.name + " " + m.stateStr).join(", ") + ")")'
done
