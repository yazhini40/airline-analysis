create database airline_delays; 
use airline_delays;

create table flights (
    year int,
    month int,
    day_of_week int,
    airline varchar(10),
    flight_number int,
    origin_airport varchar(10),
    destination_airport varchar(10),
    departure_delay int,
    arrival_delay int,
    distance int,
    cancelled tinyint,
    cancellation_reason varchar(5)
);

load data local infile 'C:/Users/YAZHINI/Downloads/archive (20)/flights_sample.csv'
into table flights
fields terminated by ','
optionally enclosed by '"'
lines terminated by '\n'
ignore 1 rows
(year, month, @day, day_of_week, airline, flight_number, @tail_number, origin_airport, destination_airport, @scheduled_departure, @departure_time, departure_delay, @taxi_out, @wheels_off, @scheduled_time, @elapsed_time, @air_time, distance, @wheels_on, @taxi_in, @scheduled_arrival, @arrival_time, arrival_delay, @diverted, cancelled, cancellation_reason, @air_system_delay, @security_delay, @airline_delay, @late_aircraft_delay, @weather_delay);

show warnings limit 20;

truncate table flights;

load data local infile 'C:/Users/YAZHINI/Downloads/archive (20)/flights_sample.csv'
into table flights
fields terminated by ','
optionally enclosed by '"'
lines terminated by '\n'
ignore 1 rows
(year, month, @day, day_of_week, airline, flight_number, @tail_number, origin_airport, destination_airport, @scheduled_departure, @departure_time, @departure_delay, @taxi_out, @wheels_off, @scheduled_time, @elapsed_time, @air_time, distance, @wheels_on, @taxi_in, @scheduled_arrival, @arrival_time, @arrival_delay, @diverted, cancelled, cancellation_reason, @air_system_delay, @security_delay, @airline_delay, @late_aircraft_delay, @weather_delay)
set
    departure_delay = nullif(@departure_delay, ''),
    arrival_delay = nullif(@arrival_delay, '');
    
select count(*) from flights;

select
    airline,
    round(avg(departure_delay), 2) as avg_departure_delay,
    round(avg(arrival_delay), 2) as avg_arrival_delay
from flights
group by airline
order by avg_arrival_delay desc;

-- which airports have the highest number of cancelled flights?

select
    origin_airport,
    count(*) as cancelled_flights
from flights
where cancelled = 1
group by origin_airport
order by cancelled_flights desc
limit 10;

-- total flights and cancellation rate (%) per airline

select
    airline,
    count(*) as total_flights,
    sum(cancelled) as cancelled_flights,
    round(sum(cancelled) * 100.0 / count(*), 2) as cancellation_rate_pct
from flights
group by airline
order by cancellation_rate_pct desc;

-- average delay by day of week

select
    day_of_week,
    round(avg(departure_delay), 2) as avg_departure_delay,
    round(avg(arrival_delay), 2) as avg_arrival_delay
from flights
group by day_of_week
order by day_of_week;

-- rank airlines by average arrival delay for each month

select
    month,
    airline,
    round(avg(arrival_delay), 2) as avg_arrival_delay,
    rank() over (partition by month order by avg(arrival_delay) desc) as delay_rank
from flights
group by month, airline
order by month, delay_rank;

-- running total of delayed flights per airline across months

select
    airline,
    month,
    count(*) as flights_that_month,
    sum(count(*)) over (partition by airline order by month) as running_total_flights
from flights
group by airline, month
order by airline, month;

-- month-over-month change in an airline's average delay using LAG()

select
    airline,
    month,
    round(avg(arrival_delay), 2) as avg_arrival_delay,
    round(avg(arrival_delay) - lag(avg(arrival_delay)) over (partition by airline order by month), 2) as change_from_prev_month
from flights
group by airline, month
order by airline, month;

-- top 3 most-delayed routes within each airline

select
    airline,
    origin_airport,
    destination_airport,
    avg_arrival_delay,
    route_rank
from (
    select
        airline,
        origin_airport,
        destination_airport,
        round(avg(arrival_delay), 2) as avg_arrival_delay,
        row_number() over (partition by airline order by avg(arrival_delay) desc) as route_rank
    from flights
    group by airline, origin_airport, destination_airport
) ranked
where route_rank <= 3
order by airline, route_rank;

create table airports (
    iata_code varchar(10),
    airport varchar(255),
    city varchar(100),
    state varchar(10),
    country varchar(50),
    latitude decimal(9,6),
    longitude decimal(9,6)
);

load data local infile 'C:/Users/YAZHINI/Downloads/archive (20)/airports.csv'
into table airports
fields terminated by ','
optionally enclosed by '"'
lines terminated by '\n'
ignore 1 rows
(iata_code, airport, city, state, country, latitude, longitude);

select * from airports limit 5;

select
    f.airline,
    o.airport as origin_airport_name,
    d.airport as destination_airport_name,
    f.avg_arrival_delay,
    f.flight_count,
    f.route_rank
from (
    select
        airline,
        origin_airport,
        destination_airport,
        round(avg(arrival_delay), 2) as avg_arrival_delay,
        count(*) as flight_count,
        row_number() over (partition by airline order by avg(arrival_delay) desc) as route_rank
    from flights
    group by airline, origin_airport, destination_airport
    having count(*) >= 5
) f
join airports o on f.origin_airport = o.iata_code
join airports d on f.destination_airport = d.iata_code
where f.route_rank <= 3
order by f.airline, f.route_rank;

-- airports that appear in the "top 5 worst for delays" in more than one month

with monthly_rank as (
    select
        month,
        origin_airport,
        round(avg(departure_delay), 2) as avg_delay,
        rank() over (partition by month order by avg(departure_delay) desc) as delay_rank
    from flights
    group by month, origin_airport
)
select
    origin_airport,
    count(*) as months_in_top5
from monthly_rank
where delay_rank <= 5
group by origin_airport
having count(*) > 1
order by months_in_top5 desc;

-- airports that show up as a top-5-worst origin in one month AND also appear as a top-5-worst destination in another month

with origin_rank as (
    select month, origin_airport as airport, rank() over (partition by month order by avg(departure_delay) desc) as delay_rank
    from flights
    group by month, origin_airport
),
destination_rank as (
    select month, destination_airport as airport, rank() over (partition by month order by avg(arrival_delay) desc) as delay_rank
    from flights
    group by month, destination_airport
)
select distinct o.airport
from origin_rank o
join destination_rank d on o.airport = d.airport
where o.delay_rank <= 5 and d.delay_rank <= 5;

-- compare two airlines' average delay and cancellation rate side-by-side for the same route

select
    a.origin_airport,
    a.destination_airport,
    a.airline as airline_1,
    a.avg_delay as airline_1_avg_delay,
    b.airline as airline_2,
    b.avg_delay as airline_2_avg_delay
from (
    select origin_airport, destination_airport, airline, round(avg(arrival_delay), 2) as avg_delay
    from flights
    group by origin_airport, destination_airport, airline
) a
join (
    select origin_airport, destination_airport, airline, round(avg(arrival_delay), 2) as avg_delay
    from flights
    group by origin_airport, destination_airport, airline
) b
on a.origin_airport = b.origin_airport
   and a.destination_airport = b.destination_airport
   and a.airline < b.airline
order by a.origin_airport, a.destination_airport;

-- comparing an airport's delay performance between two different months

select
    a.origin_airport,
    a.month as month_1,
    a.avg_delay as month_1_avg_delay,
    b.month as month_2,
    b.avg_delay as month_2_avg_delay,
    round(b.avg_delay - a.avg_delay, 2) as delay_increase
from (
    select origin_airport, month, round(avg(departure_delay), 2) as avg_delay
    from flights
    group by origin_airport, month
) a
join (
    select origin_airport, month, round(avg(departure_delay), 2) as avg_delay
    from flights
    group by origin_airport, month
) b
on a.origin_airport = b.origin_airport
   and a.month = 1
   and b.month = 7
order by delay_increase desc
limit 15;