CREATE SCHEMA IF NOT EXISTS location_weather;

CREATE TABLE IF NOT EXISTS location_weather.daily_weather (
    date DATE NOT NULL,
    latitude REAL  NOT NULL,
    longitude REAL  NOT NULL,
-- Daily Weather Variables
    temperature_2m_max REAL,
    temperature_2m_min REAL,

    CONSTRAINT daily_weather_pkey
        PRIMARY KEY (date, latitude, longitude)
);

COMMENT ON TABLE location_weather.daily_weather
    IS 'Open-metio: Дневная историческая погода по координатам';