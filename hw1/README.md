# Наивный процесс загрузки и обработки данных

**Цель** учебного проекта - реализовать последовательный процесс:
- извлечения данных из внешего источника;
- загрузки в локальное хранилище без изменений;
- выполнить подготовку данных для хранения в целевой базе данных.

Описанный последовательный процесс наиболее подходит под метод работы с данными - Extract Load Transform (ELT) pipeline.

## Источник данных

### Обоснование выбора источника данных

Выбран источник данных [Open-Metio: Historical Weather API](https://open-meteo.com/en/docs/historical-weather-api).

Источник данных выбран по критериям - свободный доступ, объем данных, структурированные данные. 

Выбран источник данных - [Open-Meteo Historical Weather API Documentation](https://open-meteo.com/en/docs/historical-weather-api)

&check;  **Gap-free** and **consistent** historical weather data using weather reanalysis from ERA5 (0.25°, from 1940) and ERA5-Land (0.1°, from 1950) and ECMWF IFS (9 km, from 2017). 

Выбранный источник данных предоставляет исторические данные о погоде, подготовленные на основе реальных данных от моделей. В данных нет пропусков, это последовательные значения на параметров усредненных за каждый час (`hourly`) и день (`daily`).

### Описание схемы данных

[API Documentation](https://open-meteo.com/en/docs/historical-weather-api#api_documentation)

В выполненной работе используются [дневные значения параметров](https://open-meteo.com/en/docs/historical-weather-api#daily_parameter_definition):
- `temperature_2m_max`, `temperature_2m_min` - максимальная и минимальная температура воздуха на высоте 2 метров от поверхности.

Точка доступа (the API endpoint): `https://archive-api.open-meteo.com/v1/archive`

Обязательные переменные:
- `latitude`, `longitude` - географические координаты места, пример: `&latitude=52.52&longitude=13.41`
- `start_date`, `end_date` - временной интервал в формате ISO8601 (`yyyy-mm-dd`)

[Пример запроса](https://archive-api.open-meteo.com/v1/archive?latitude=35.6895&longitude=139.6917&start_date=2025-01-01&end_date=2025-12-31&daily=temperature_2m_max,temperature_2m_min&timezone=auto):

`https://archive-api.open-meteo.com/v1/archive?latitude=35.6895&longitude=139.6917&start_date=2025-01-01&end_date=2025-12-31&daily=temperature_2m_max,temperature_2m_min&timezone=auto`

Ответ, в формате JSON:

```json
# json
{
    "latitude":35.676624,
    "longitude":139.69112,
    "generationtime_ms":0.6492137908935547,
    "utc_offset_seconds":32400,
    "timezone":"Asia/Tokyo",
    "timezone_abbreviation":"GMT+9",
    "elevation":40.0,"
    daily_units":{
        "time":"iso8601",
        "temperature_2m_max":"°C",
        "temperature_2m_min":"°C"
    },
"daily":{
    "time":["2025-01-01","2025-01-02","2025-01-03",...,"2025-12-30","2025-12-31"],
    "temperature_2m_max":[11.2,13.1,6.2,...,13.8,12.1],
    "temperature_2m_min":[4.2,1.7,2.5,...,0.9,2.2]
    }
}

```
## Целевая таблица

Целевая таблица создается при инициализации сервиса базы данных в контейнере Docker запросом (`/init/init.sql`):

```sql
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
```

Первичный ключ задан из трех столбцов (`date`, `latitude`, `longitude`) обеспечивает идемпотентность сохранения данных.

## Создание инфраструктуры в Docker

В файле `compose.yaml` описана инфраструктура из двух сервисов:

- `minio` - S3 совместимый сервис
- `db` - PostgreSQL 18



## Реализация наивного процесса загрузки и обработки данных

Процесс разовой загрузки и обработки данных реализован в файле `/notebooks/elt.ipynb`.

### Архитектура процесса (pipeline)
```mermaid
flowchart TD
    A[Open-Meteo Historical API<br/>archive-api.open-meteo.com] -->|openmeteo-requests| B[Jupyter Notebook<br/>Extract]
    B -->|raw JSON| C[MinIO S3<br/>bucket location-weather]
    C -->| read JSON | D[Transform]
    D -->|INSERT ... ON CONFLICT DO NOTHING| E[(PostgreSQL<br/>historical_weather.location_weather.daily_weather)]
    E --> F[Verify<br/>COUNT + LIMIT 5]
```


## Запуск

### Клонирование репозитория и настройка

Клонировать репозиторий, перейти в директорию `hw1`.
```bash
git clone <URL_РЕПОЗИТОРИЯ>
cd <имя-репозитория>/hw1
```

### Запуск инфраструктуры

Требует установленного Docker, Docker Compose.

Создать файл с переменными окружения
```bash
cp .env.example .env
```

Запускать из дирректории `hw1` (ищет файл `compose.yaml`)

```bash
docker compose up -d
```

Результат - созданы три ресурса, запущены два контейнера.


```bash
docker compose ps
```
Результат - два запущенных контейнера.

### Установка окружения

```bash
# hw1/
uv python pin 3.12
uv lock
uv sync
```

### Запуск процесса

Запустить файл ноутбука на выполнение
```bash
# hw1/
uv run python -m ipykernel install --user --name hw1 --display-name "DE hw-1 (Python 3.12)"
uv run jupyter lab ./notebooks/elt.ipynb

```

В ноутбуку выбрать kernel `DE hw-1 (Python 3.12)`.

Запустить на выволнение. Результат в последней ячейке - пример данных из базы данных.

Повторный запуск не создает новых данных в базе данных.

### Остановка инфраструктуры

Остановка, данные сохраняются.
```bash
docker compose down
```

Остановка и удаление данных.
```bash
docker compose down -v
```

## Результат выполнения процесса

Пример первых пяти строк.

![5 rows](./notebooks/hw1-5rows.jpg)


## Возможные улучшения

- **Оркестрация** - AirFlow - заменить ручной запуск выполнением направленного графа задач
- **Инкрементальная загрузка** - в запросах загружать только новые данные
- **Модель данных** - описать данные моделью, добавить выбор места по имени, запросом в отдельный API ([Open-Meteo: Geocoding API](https://open-meteo.com/en/docs/geocoding-api)), загрузка нескольких мест (городов)
- Формат исходных данных - использовать Parquet, меньше размер хранимых данных, бустрее чтение
- **Тесты** - добавить тесты, например контроль результата преобразований
- **Содание хранилища** со слоями и схемой данных
