"""
Project: Export COVID-19 Data to MySQL
Skills:
- Loading and basic validation of CSV data using Pandas
- Automatic detection and conversion of data types (e.g. float to nullable Int64)
- Connecting to MySQL database via SQLAlchemy
- Creating SQL table with composite Primary Key
- Logging missing or problematic rows

"""

import pandas as pd
from sqlalchemy import create_engine, types, text

# -------- 1. Load CSV file into DataFrame --------
csv_path = 'C:/Users/adria/Downloads/CovidDeaths.csv'

# Read data with specified separators and skip bad lines.
df = pd.read_csv(csv_path, sep=';', decimal=',', quotechar='"', on_bad_lines='skip', keep_default_na=True)

# Convert 'date' column to datetime type using 'dd.mm.yyyy' format
df['date'] = pd.to_datetime(df['date'], format='%d.%m.%Y', errors='coerce')

# Automatically convert floats with all-integer values to Pandas nullable integer type 'Int64'
for col in df.select_dtypes(include=['float']).columns:
    if (df[col].dropna() % 1 == 0).all():
        df[col] = df[col].astype('Int64')

# Display a quick preview of the DataFrame and summary information
print("Data preview:")
print(df.head()) # Show first 5 rows to verify the data was read correctly
print(f"Number of rows: {len(df)}, number of columns: {len(df.columns)}")
print("\nMissing values per column:")
print(df.isnull().sum()) # Count and display missing/null values per column for data quality check

# -------- 2. Map Pandas data types to SQL column types --------
sql_types = {}
for col in df.columns:
    if col == 'population':
        sql_types[col] = types.BigInteger()
    elif pd.api.types.is_integer_dtype(df[col]):
        sql_types[col] = types.Integer()
    elif pd.api.types.is_float_dtype(df[col]):
        sql_types[col] = types.Float()
    elif pd.api.types.is_datetime64_any_dtype(df[col]):
        sql_types[col] = types.DateTime()
    else:
        sql_types[col] = types.VARCHAR(length=50)


# -------- 3. Connect to MySQL database --------
engine = create_engine('mysql+pymysql://root:password@localhost/data_exploration_project1')

# -------- 4. Export DataFrame to MySQL table --------
df.to_sql(
    'deaths',
    con=engine,
    if_exists='replace',
    index=False,
    dtype=sql_types
)

# -------- 5. Add composite Primary Key --------
with engine.connect() as conn:
    # Set composite primary key on 'iso_code' and 'date' columns
    conn.execute(text("ALTER TABLE vaccinations ADD PRIMARY KEY (iso_code, date);"))

print("\nData successfully loaded into MySQL table 'vaccinations' with PRIMARY KEY (iso_code, date)!")
