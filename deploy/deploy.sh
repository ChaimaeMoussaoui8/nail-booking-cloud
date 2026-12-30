#!/bin/bash
set -e

TAG="$1"
cd /opt/nail-booking

PREV=$(grep -s '^IMAGE_TAG=' .env | cut -d= -f2 || true)

echo "IMAGE_TAG=$TAG" > .env
docker compose pull catalog appointments
docker compose up -d --no-deps catalog appointments

for i in $(seq 1 30); do
  if curl -fs http://localhost:8001/services > /dev/null && curl -fs http://localhost:8002/technicians > /dev/null; then
    docker compose ps
    echo "DEPLOY_OK $TAG"
    exit 0
  fi
  sleep 2
done

echo "DEPLOY_FAILED $TAG"
if [ -n "$PREV" ]; then
  echo "IMAGE_TAG=$PREV" > .env
  docker compose up -d --no-deps catalog appointments
  echo "ROLLBACK $PREV"
fi
exit 1
