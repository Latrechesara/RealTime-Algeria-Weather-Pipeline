CREATE DATABASE IF NOT EXISTS weather_analytics;

CREATE TABLE IF NOT EXISTS weather_analytics.weather_metrics (
    city LowCardinality(String),
    country LowCardinality(String),
    temperature Float32,
    feels_like Float32,
    humidity UInt8,
    pressure UInt32,
    wind_speed Float32,
    weather_description String,
    timestamp DateTime
) ENGINE = MergeTree()
ORDER BY (city, timestamp);

CREATE TABLE IF NOT EXISTS weather_analytics.weather_metrics_kafka (
    city String,
    country String,
    temperature Float32,
    feels_like Float32,
    humidity UInt8,
    pressure UInt32,
    wind_speed Float32,
    weather_description String,
    timestamp UInt64
) ENGINE = Kafka
SETTINGS kafka_broker_list = 'kafka:29092',
         kafka_topic_list = 'weather_metrics',
         kafka_group_name = 'clickhouse_weather_consumer_group',
         kafka_format = 'JSONEachRow';

CREATE MATERIALIZED VIEW IF NOT EXISTS weather_analytics.weather_metrics_mv
TO weather_analytics.weather_metrics AS
SELECT
    city,
    country,
    temperature,
    feels_like,
    humidity,
    pressure,
    wind_speed,
    weather_description,
    toDateTime(timestamp) AS timestamp
FROM weather_analytics.weather_metrics_kafka;
