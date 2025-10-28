#!/usr/bin/env bash
set -e

echo "⏳ Waiting for database $POSTGRES_HOST:$POSTGRES_PORT..."
until nc -z "$POSTGRES_HOST" "$POSTGRES_PORT"; do
  sleep 1
done
echo "✅ Database is up!"

if [ ! -f "/app/manage.py" ]; then
  echo "📦 Creating Django project 'core'..."
  django-admin startproject core /app
fi

cd /app

if ! grep -q "DJANGO_SETTINGS_FROM_ENV" core/settings.py; then
  cat >> core/settings.py <<'PY'
# DJANGO_SETTINGS_FROM_ENV
import os
ALLOWED_HOSTS = ["*"]
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.postgresql",
        "NAME": os.getenv("POSTGRES_DB", "postgres"),
        "USER": os.getenv("POSTGRES_USER", "postgres"),
        "PASSWORD": os.getenv("POSTGRES_PASSWORD", "postgres"),
        "HOST": os.getenv("POSTGRES_HOST", "db"),
        "PORT": os.getenv("POSTGRES_PORT", "5432"),
    }
}
PY
fi

echo "📚 Running migrations..."
python manage.py migrate --noinput

echo "🚀 Starting Gunicorn..."
exec gunicorn core.wsgi:application --bind 0.0.0.0:8000 --workers 3
