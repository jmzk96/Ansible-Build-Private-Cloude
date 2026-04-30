create keyspace if not exists imbiss with replication =  {'class': 'SimpleStrategy', 'replication_factor': '3'}  AND durable_writes = true;
CREATE TABLE IF NOT EXISTS imbiss.alterImbiss(
        nummer int,
        name text,
        beschreibung text,
        preis float,
        extra int,
        PRIMARY KEY(nummer));


create keyspace if not exists climate with replication = {'class':'SimpleStrategy', 'replication_factor':3};

use climate;

drop table if exists station;
create table station (
    station_id int,
    name text,
    region text,
    primary key ((station_id))
);

drop table if exists station_location;
create table station_location (
    station_id int,
    location_format text,
    latitude text,
    longitude text,
    altitude int,
    primary key ((station_id), location_format)
);


drop table if exists observation_daily;
create table observation_daily (
    station_id int,
    observation_date date,
    observation_year int,
    observation_month int,
    observation_day int,
    quality int,
    min_temperature double,
    avg_temperature double,
    max_temperature double,
    air_pressure double,
    vapour_pressure double,
    primary key ((station_id), observation_date)
);


use climate;

copy station (station_id, name, region) from '/SHARE/skripte/data/station.csv' with delimiter=',';

copy station_location (station_id, location_format, latitude, longitude, altitude) from '/SHARE/skripte/data/station_location.csv' with delimiter=',';
