-- 02_ddl.sql — capital_markets_desk_performance (Snowflake)
-- 11 dimensions + 7 facts. Same tables and columns, in the same order, as bigquery/ and databricks/.
-- Money and index levels are NUMBER(18,2). PRIMARY KEY and FOREIGN KEY are declared (Snowflake keeps them as unenforced metadata).
-- Column order matches the CSV header (COPY INTO is positional). <% database %> / <% schema %> are passed by load.sh.

USE SCHEMA <% database %>.<% schema %>;


CREATE OR REPLACE TABLE dim_date (
  date_id                           DATE NOT NULL,
  year_num                          NUMBER(38,0),
  quarter_num                       NUMBER(38,0),
  quarter_label                     VARCHAR,
  month_num                         NUMBER(38,0),
  month_name                        VARCHAR,
  year_month                        VARCHAR,
  month_end_date                    DATE,
  quarter_end_date                  DATE,
  day_of_month                      NUMBER(38,0),
  day_of_week_num                   NUMBER(38,0),
  day_name                          VARCHAR,
  is_weekend                        BOOLEAN,
  is_us_trading_day                 BOOLEAN,
  us_holiday_name                   VARCHAR,
  is_month_end                      BOOLEAN,
  is_quarter_end                    BOOLEAN,
  is_last_trading_day_of_month      BOOLEAN,
  is_last_trading_day_of_quarter    BOOLEAN,
  is_last_trading_day_of_year       BOOLEAN,
  prior_us_trading_day              DATE,
  PRIMARY KEY (date_id)
);

CREATE OR REPLACE TABLE dim_region (
  region_id                         NUMBER(38,0) NOT NULL,
  region_code                       VARCHAR,
  region_name                       VARCHAR,
  PRIMARY KEY (region_id)
);

CREATE OR REPLACE TABLE dim_metro (
  metro_id                          NUMBER(38,0) NOT NULL,
  metro_name                        VARCHAR,
  country                           VARCHAR,
  region_id                         NUMBER(38,0),
  metro_type                        VARCHAR,
  PRIMARY KEY (metro_id),
  FOREIGN KEY (region_id) REFERENCES dim_region (region_id)
);

CREATE OR REPLACE TABLE dim_business_line (
  business_line_id                  NUMBER(38,0) NOT NULL,
  business_line_name                VARCHAR,
  business_line_description         VARCHAR,
  PRIMARY KEY (business_line_id)
);

CREATE OR REPLACE TABLE dim_legal_entity (
  legal_entity_id                   NUMBER(38,0) NOT NULL,
  legal_entity_code                 VARCHAR,
  legal_entity_name                 VARCHAR,
  legal_entity_type                 VARCHAR,
  country                           VARCHAR,
  region_id                         NUMBER(38,0),
  PRIMARY KEY (legal_entity_id),
  FOREIGN KEY (region_id) REFERENCES dim_region (region_id)
);

CREATE OR REPLACE TABLE dim_product (
  product_id                        NUMBER(38,0) NOT NULL,
  product_code                      VARCHAR,
  product_name                      VARCHAR,
  asset_class                       VARCHAR,
  product_type                      VARCHAR,
  business_line_id                  NUMBER(38,0),
  is_flow_product                   BOOLEAN,
  is_derivative                     BOOLEAN,
  PRIMARY KEY (product_id),
  FOREIGN KEY (business_line_id) REFERENCES dim_business_line (business_line_id)
);

CREATE OR REPLACE TABLE dim_channel (
  channel_id                        NUMBER(38,0) NOT NULL,
  channel_code                      VARCHAR,
  channel_name                      VARCHAR,
  channel_group                     VARCHAR,
  counts_as_electronic              BOOLEAN,
  counts_in_client_flow             BOOLEAN,
  channel_description               VARCHAR,
  PRIMARY KEY (channel_id)
);

CREATE OR REPLACE TABLE dim_index (
  index_id                          NUMBER(38,0) NOT NULL,
  index_code                        VARCHAR,
  index_name                        VARCHAR,
  index_family                      VARCHAR,
  return_type                       VARCHAR,
  index_description                 VARCHAR,
  currency                          VARCHAR,
  constituent_count                 NUMBER(38,0),
  is_headline_level                 BOOLEAN,
  PRIMARY KEY (index_id)
);

CREATE OR REPLACE TABLE dim_client (
  client_id                         NUMBER(38,0) NOT NULL,
  client_code                       VARCHAR,
  client_name                       VARCHAR,
  client_segment                    VARCHAR,
  client_industry                   VARCHAR,
  domicile_country                  VARCHAR,
  coverage_region_id                NUMBER(38,0),
  internal_rating                   VARCHAR,
  onboarded_date                    DATE,
  PRIMARY KEY (client_id),
  FOREIGN KEY (coverage_region_id) REFERENCES dim_region (region_id)
);

CREATE OR REPLACE TABLE dim_netting_set (
  netting_set_id                    NUMBER(38,0) NOT NULL,
  netting_set_code                  VARCHAR,
  client_id                         NUMBER(38,0),
  legal_entity_id                   NUMBER(38,0),
  agreement_type                    VARCHAR,
  is_margined                       BOOLEAN,
  csa_threshold_usd                 NUMBER(18,2),
  PRIMARY KEY (netting_set_id),
  FOREIGN KEY (client_id) REFERENCES dim_client (client_id),
  FOREIGN KEY (legal_entity_id) REFERENCES dim_legal_entity (legal_entity_id)
);

CREATE OR REPLACE TABLE dim_trade (
  trade_id                          NUMBER(38,0) NOT NULL,
  trade_ref                         VARCHAR,
  netting_set_id                    NUMBER(38,0),
  product_id                        NUMBER(38,0),
  trade_date                        DATE,
  maturity_date                     DATE,
  currency_pair                     VARCHAR,
  notional_usd                      NUMBER(18,2),
  client_direction                  VARCHAR,
  PRIMARY KEY (trade_id),
  FOREIGN KEY (netting_set_id) REFERENCES dim_netting_set (netting_set_id),
  FOREIGN KEY (product_id) REFERENCES dim_product (product_id)
);

CREATE OR REPLACE TABLE fact_index_daily (
  index_id                          NUMBER(38,0) NOT NULL,
  trade_date                        DATE NOT NULL,
  open_level                        NUMBER(18,2),
  high_level                        NUMBER(18,2),
  low_level                         NUMBER(18,2),
  close_level                       NUMBER(18,2),
  PRIMARY KEY (index_id, trade_date),
  FOREIGN KEY (index_id) REFERENCES dim_index (index_id),
  FOREIGN KEY (trade_date) REFERENCES dim_date (date_id)
);

CREATE OR REPLACE TABLE fact_trade_exposure_daily (
  business_date                     DATE NOT NULL,
  trade_id                          NUMBER(38,0) NOT NULL,
  netting_set_id                    NUMBER(38,0),
  product_id                        NUMBER(38,0),
  mtm_usd                           NUMBER(18,2),
  standalone_rc_usd                 NUMBER(18,2),
  PRIMARY KEY (business_date, trade_id),
  FOREIGN KEY (business_date) REFERENCES dim_date (date_id),
  FOREIGN KEY (trade_id) REFERENCES dim_trade (trade_id),
  FOREIGN KEY (netting_set_id) REFERENCES dim_netting_set (netting_set_id),
  FOREIGN KEY (product_id) REFERENCES dim_product (product_id)
);

CREATE OR REPLACE TABLE fact_netting_set_exposure_daily (
  business_date                     DATE NOT NULL,
  netting_set_id                    NUMBER(38,0) NOT NULL,
  net_mtm_usd                       NUMBER(18,2),
  collateral_held_usd               NUMBER(18,2),
  replacement_cost_usd              NUMBER(18,2),
  pfe_addon_usd                     NUMBER(18,2),
  ead_usd                           NUMBER(18,2),
  PRIMARY KEY (business_date, netting_set_id),
  FOREIGN KEY (business_date) REFERENCES dim_date (date_id),
  FOREIGN KEY (netting_set_id) REFERENCES dim_netting_set (netting_set_id)
);

CREATE OR REPLACE TABLE fact_client_rwa_daily (
  business_date                     DATE NOT NULL,
  client_id                         NUMBER(38,0) NOT NULL,
  legal_entity_id                   NUMBER(38,0) NOT NULL,
  risk_type                         VARCHAR NOT NULL,
  rwa_usd                           NUMBER(18,2),
  PRIMARY KEY (business_date, client_id, legal_entity_id, risk_type),
  FOREIGN KEY (business_date) REFERENCES dim_date (date_id),
  FOREIGN KEY (client_id) REFERENCES dim_client (client_id),
  FOREIGN KEY (legal_entity_id) REFERENCES dim_legal_entity (legal_entity_id)
);

CREATE OR REPLACE TABLE fact_pnl_monthly (
  month_end_date                    DATE NOT NULL,
  region_id                         NUMBER(38,0) NOT NULL,
  business_line_id                  NUMBER(38,0) NOT NULL,
  net_revenue_usd                   NUMBER(18,2),
  PRIMARY KEY (month_end_date, region_id, business_line_id),
  FOREIGN KEY (month_end_date) REFERENCES dim_date (date_id),
  FOREIGN KEY (region_id) REFERENCES dim_region (region_id),
  FOREIGN KEY (business_line_id) REFERENCES dim_business_line (business_line_id)
);

CREATE OR REPLACE TABLE fact_headcount_monthly (
  month_end_date                    DATE NOT NULL,
  metro_id                          NUMBER(38,0) NOT NULL,
  business_line_id                  NUMBER(38,0) NOT NULL,
  employee_headcount                NUMBER(38,0),
  contractor_headcount              NUMBER(38,0),
  PRIMARY KEY (month_end_date, metro_id, business_line_id),
  FOREIGN KEY (month_end_date) REFERENCES dim_date (date_id),
  FOREIGN KEY (metro_id) REFERENCES dim_metro (metro_id),
  FOREIGN KEY (business_line_id) REFERENCES dim_business_line (business_line_id)
);

CREATE OR REPLACE TABLE fact_client_flow_monthly (
  month_end_date                    DATE NOT NULL,
  client_id                         NUMBER(38,0) NOT NULL,
  product_id                        NUMBER(38,0) NOT NULL,
  channel_id                        NUMBER(38,0) NOT NULL,
  sales_region_id                   NUMBER(38,0),
  booking_legal_entity_id           NUMBER(38,0),
  notional_usd                      NUMBER(18,2),
  trade_count                       NUMBER(38,0),
  PRIMARY KEY (month_end_date, client_id, product_id, channel_id),
  FOREIGN KEY (month_end_date) REFERENCES dim_date (date_id),
  FOREIGN KEY (client_id) REFERENCES dim_client (client_id),
  FOREIGN KEY (product_id) REFERENCES dim_product (product_id),
  FOREIGN KEY (channel_id) REFERENCES dim_channel (channel_id),
  FOREIGN KEY (sales_region_id) REFERENCES dim_region (region_id),
  FOREIGN KEY (booking_legal_entity_id) REFERENCES dim_legal_entity (legal_entity_id)
);
