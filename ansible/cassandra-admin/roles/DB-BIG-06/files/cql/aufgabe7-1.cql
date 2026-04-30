USE climate;

drop table if exists observation_daily;

CREATE TABLE IF NOT EXISTS observation_daily (
    station_id int,
    observation_date text,
    observation_year int,
    observation_month int,
    observation_day int,
    quality int,
    min_temperature double,
    avg_temperature double,
    max_temperature double,
    air_pressure double,
    vapour_pressure double,
    PRIMARY KEY ((station_id), observation_date)
);

COPY observation_daily (station_id, observation_date, observation_year, observation_month, observation_day, quality, min_temperature, avg_temperature, max_temperature, air_pressure, vapour_pressure) FROM '/SHARE/skripte/data/aufgabe7-1.csv' WITH delimiter=',';
