--В этом скрипте буду делать базу данных по фродовым транзакциям
SELECT 'CREATE DATABASE fraud_de'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'fraud_de')\gexec
\c fraud;


CREATE TABLE IF NOT EXISTS holders(
    id SERIAL,
    first VARCH AR(20),
    last VARCHAR(20),
    job VARCHAR(70),
    gender VARCHAR(1) CHECK(gender IN ('M', 'F')),
    dob DATE,
    age INTEGER,
    zip INTEGER CHECK(zip >= 0),
    PRIMARY KEY(id)
);

CREATE TABLE IF NOT EXISTS cards(
    id  SERIAL,
    cc_num VARCHAR(50),
    holder_id INTEGER,
    PRIMARY KEY(id),
    FOREIGN KEY(holder_id) REFERENCES holders(id)
);

CREATE TABLE IF NOT EXISTS cities(
    id SERIAL,
    city VARCHAR(30),
    state VARCHAR(2),
    city_pop INTEGER,
    PRIMARY KEY(id)
);


CREATE TABLE IF NOT EXISTS merchants(
    id SERIAL,
    merchant VARCHAR(50),
    street VARCHAR(100),
    city_id INTEGER,
    merch_lat DOUBLE PRECISION,
    merch_long DOUBLE PRECISION,
    merch_zipcode INTEGER CHECK(merch_zipcode>=0),
    PRIMARY KEY(id),
    FOREIGN KEY(city_id) REFERENCES cities(id)
);

CREATE TABLE IF NOT EXISTS categories(
    id SERIAL,
    category VARCHAR(20),
    PRIMARY KEY(id)
);


CREATE TABLE IF NOT EXISTS transactions(
    id SERIAL,
    --"timestamp" TIMESTAMP,
    amt DECIMAL(20, 10) CHECK(amt >=0),
    trans_num VARCHAR(100),
    unix_time INTEGER CHECK (unix_time>=0) ,
    is_fraud INTEGER CHECK(is_fraud in (0,1)),
    lat DOUBLE PRECISION,
    long DOUBLE PRECISION,
    card_id INTEGER NOT NULL,
    merchant_id INTEGER,
    category_id INTEGER,
    trans_year INTEGER,
    trans_month INTEGER,
    trans_day INTEGER,
    trans_time TIME,
    part_day VARCHAR(50),
    PRIMARY KEY(id),
    FOREIGN KEY(card_id) REFERENCES cards(id),
    FOREIGN KEY(merchant_id) REFERENCES merchants(id),
    FOREIGN KEY(category_id) REFERENCES categories(id)
    
);




CREATE TABLE IF NOT EXISTS "all"(
    --"Unnamed: 0" INTEGER,
    --trans_date_trans_time TIMESTAMP,
    cc_num   VARCHAR(50),
    merchant VARCHAR(100),
    category VARCHAR(20),
    amt DECIMAL(20,10),
    first VARCHAR(20),
    last VARCHAR(20),
    gender VARCHAR(1) CHECK(gender IN ('M', 'F')),
    street VARCHAR(50),
    city VARCHAR(30),
    state VARCHAR(2),
    zip INTEGER,
    lat DOUBLE PRECISION,
    long DOUBLE PRECISION,
    city_pop INTEGER,
    job VARCHAR(100),
    dob DATE,
    trans_num VARCHAR(100),
    unix_time INTEGER,
    merch_lat DOUBLE PRECISION,
    merch_long DOUBLE PRECISION,
    is_fraud INTEGER,
    merch_zipcode INTEGER,
    age INTEGER,
    trans_year INTEGER,
    trans_month INTEGER,
    trans_day INTEGER,
    trans_time TIME,
    part_day VARCHAR(50),

);
-- Здесь нужно поправить порядок таблиц, CHECK, типы данных для PostgreSQL

\copy "all" FROM 'C:\Users\123\Desktop\Искусственный интеллект\DE\hw1\data\credit_card_transactions.csv' DELIMITER ',' CSV HEADER ENCODING 'UTF-8';

--ALTER TABLE "all" DROP COLUMN "Unnamed: 0";

---Это скрипт вставляет данные в базу
-- Нам нужно сделать, чтобы при добавлении не добавлялись дупликаты, если такие данные уже есть в таблице
CREATE UNIQUE INDEX IF NOT EXISTS uq_holders
    ON holders (first, last, job, gender, dob, zip) NULLS NOT DISTINCT;

INSERT INTO holders (first, last, job, gender, dob, zip)
    SELECT DISTINCT first, last, job, gender, dob, zip FROM "all"
    ON CONFLICT (first, last, job, gender, dob, zip) DO NOTHING;

CREATE UNIQUE INDEX IF NOT EXISTS uq_cc_num
    ON cards(cc_num);

INSERT INTO cards (cc_num, holder_id )
    SELECT DISTINCT "all".cc_num, holders.id FROM "all"
    JOIN  holders ON "all".first = holders.first and "all".last = holders.last and
    "all".job = holders.job and "all".dob = holders.dob and "all".gender = holders.gender
    and "all".zip = holders.zip
    ON CONFLICT (cc_num) DO NOTHING;  


CREATE UNIQUE INDEX IF NOT EXISTS uq_cities
    ON cities(city, state);

INSERT INTO cities(city, state, city_pop)
    SELECT DISTINCT city, state, city_pop FROM "all"
    ON CONFLICT (city, state) DO NOTHING;

CREATE UNIQUE INDEX IF NOT EXISTS uq_merchants
    ON merchants(merchant, city_id, merch_lat, merch_long);

INSERT INTO merchants(street, merchant, city_id, merch_lat, merch_long, merch_zipcode)
    SELECT DISTINCT "all".street,"all".merchant, cities.id, "all".merch_lat, "all".merch_long,
    "all".merch_zipcode FROM "all"  JOIN cities
    ON "all".city = cities.city AND "all".state = cities.state AND "all".city_pop = cities.city_pop
    ON CONFLICT (merchant, city_id, merch_lat, merch_long) DO NOTHING;


INSERT INTO categories(category)
    SELECT DISTINCT category FROM "all"
    ON CONFLICT DO NOTHING;

-- Наверное, скрипт дальше будет долго выполняться, поэтому нужно создать индекс

-- CREATE INDEX "card" ON cards(cc_num);
--CREATE INDEX "merchant" ON merchants(merch_lat, merch_long);

INSERT INTO transactions(timestamp, amt, trans_num, unix_time,  lat, long, card_id, merchant_id, category_id)
    SELECT DISTINCT "all".trans_date_trans_time, "all".amt, "all".trans_num, "all".unix_time, 
    "all".lat, "all".long, cards.id, merchants.id, categories.id   FROM "all" JOIN
    cards ON "all".cc_num = cards.cc_num JOIN merchants ON "all".merch_lat = merchants.merch_lat AND
    "all".merch_long = merchants.merch_long JOIN  categories ON "all".category = categories.category
    ON CONFLICT DO NOTHING;

DROP TABLE "all";