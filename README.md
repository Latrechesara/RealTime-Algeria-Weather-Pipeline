# 🇩🇿 MeteoFlow-DZ — Real-Time Weather Streaming Pipeline

[Watch MeteoFlow-DZ Demo Video](./assets/openweather_dz.mp4)


**MeteoFlow-DZ** is an end-to-end, containerized real-time weather analytics pipeline for Algeria. It streams live weather telemetry from the OpenWeather API into **Apache Kafka (KRaft)**, ingests it natively into **ClickHouse** via the **Kafka Table Engine + Materialized View**, and visualizes live metrics on an interactive **Plotly Dash** dashboard.

![MeteoFlow-DZ Dashboard](./assets/open_weather__dz.png)

---

## 🏗️ Architecture

```
OpenWeather API
      │
      ▼
[ weather_producer ]  (Python + uv, src/producer.py)
      │  JSONEachRow -> topic: weather_metrics
      ▼
[ weather_kafka ]     (Confluent Kafka 7.6.0 KRaft, :9092 / :29092)
      │
      ▼
[ weather_clickhouse ] (ClickHouse 24.8, :8123 / :9000)
   ├── weather_analytics.weather_metrics_kafka  (ENGINE = Kafka)
   ├── weather_analytics.weather_metrics_mv     (MATERIALIZED VIEW)
   └── weather_analytics.weather_metrics        (ENGINE = MergeTree)
      │
      ▼
[ weather_dashboard ] (Dash + Plotly + Bootstrap, :8050)
```

* **Ingestion Method:** Native ClickHouse Kafka Engine + Materialized View (no separate Python consumer script required).
* **Schema Automation:** `clickhouse/init/01_init.sql` is mounted to `/docker-entrypoint-initdb.d` and automatically initializes the database, tables, and materialized view on a fresh `clickhouse_data` volume.
* **Healthcheck Ordering:** `producer` waits for `kafka` to be healthy; `dashboard` waits for `clickhouse` to be healthy.

---

## 📂 Project Structure

```text
realtime_weather/
├── clickhouse/
│   └── init/
│       └── 01_init.sql          # Auto-init DDL (database, MergeTree, Kafka engine, MV)
├── intructions/                 # Step-by-step project documentation & notes
├── src/
│   ├── __init__.py
│   ├── app.py                   # Dash + Plotly real-time dashboard
│   └── producer.py              # OpenWeather -> Kafka producer
├── .env                         # Local secrets (OPENWEATHER_API_KEY) — not committed
├── .gitignore
├── docker-compose.yml           # Full stack orchestration
├── Dockerfile                   # Python 3.12-slim + uv (WORKDIR /app/src)
├── pyproject.toml               # Python project dependencies
└── uv.lock                      # Locked dependency graph
```

---

## ✨ Dashboard Features (`src/app.py`)

* **Interactive Algeria Telemetry Map** (`carto-darkmatter`): Displays live temperature markers sized by humidity across 8 Algerian cities:
  * Algiers, Oran, Constantine, Annaba, Sétif, Ouargla, Ghardaïa, and Tamanghasset.
* **Live KPIs:**
  * **National Average Temperature** (°C)
  * **Hottest Algerian Location** (City + °C)
* **Humidity vs. Wind Dynamics:** Dark-themed scatter plot sized by temperature.
* **Auto-Refresh:** Polls ClickHouse every **4 seconds** using `argMax(..., timestamp)` to fetch the latest reading per city.

---

## ⚙️ Prerequisites

* [Docker](https://www.docker.com/) & Docker Compose v2+
* An [OpenWeather API Key](https://openweathermap.org/api)

---

## 🚀 Quick Start

### 1. Configure Environment Variables

Create a `.env` file in the project root:

```env
OPENWEATHER_API_KEY=your_openweather_api_key_here
```

### 2. Start the Stack

Build and launch all services in detached mode:

```bash
docker compose up -d --build
```

Check that `weather_kafka` and `weather_clickhouse` report `healthy` and that `weather_producer` and `weather_dashboard` are running:

```bash
docker compose ps
```

### 3. Open the Dashboard

Navigate to:

```text
http://localhost:8050/
```

*(Note: Flask/Dash logs display `http://0.0.0.0:8050/` as the bind address; always open `http://localhost:8050/` in your browser.)*

---

## 🔍 Verification & Useful Commands

### Check ClickHouse Schema & Row Count

```bash
docker exec weather_clickhouse clickhouse-client --user default --password weather123 --query "SHOW TABLES FROM weather_analytics"
docker exec weather_clickhouse clickhouse-client --user default --password weather123 --query "SELECT count() FROM weather_analytics.weather_metrics"
```

### Check Kafka Topics

```bash
docker exec weather_kafka kafka-topics --bootstrap-server localhost:9092 --list
```

### Check ClickHouse Kafka Consumer Status

```bash
docker exec weather_clickhouse clickhouse-client --user default --password weather123 --query "SELECT table, consumer_id, last_poll_time, num_messages_read FROM system.kafka_consumers WHERE database = 'weather_analytics'"
```

### View Service Logs

```bash
docker logs --tail 20 weather_producer
docker logs --tail 20 weather_dashboard
docker logs --tail 40 weather_clickhouse
```

---

## 💾 Persistence & Volume Management

* **Normal restarts** (`docker compose restart` or `docker compose up -d`): Your `clickhouse_data` volume is preserved, so you do **not** need to re-run any table or view initialization.
* **Fresh schema reset** (`docker compose down -v && docker compose up -d --build`): Wipes `clickhouse_data` and triggers ClickHouse to automatically re-run `clickhouse/init/01_init.sql` on startup.

---

## 🛠️ Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Packaging** | `uv`, Python 3.12 |
| **Streaming** | Apache Kafka 7.6.0 (KRaft mode) |
| **Storage / OLAP** | ClickHouse 24.8 (Kafka Engine, Materialized View, MergeTree) |
| **Visualization** | Plotly Dash, Dash Bootstrap Components (`DARKLY`), Pandas |
| **Orchestration** | Docker & Docker Compose |

---

## 📝 Notes on Local Development

* `src/app.py` reads `CLICKHOUSE_HOST` from the environment (defaulting to `localhost` when run outside Docker, and set to `clickhouse` inside `docker-compose.yml`).
* ClickHouse credentials are standardized across Compose and the dashboard (`default` / `weather123`, database `weather_analytics`).