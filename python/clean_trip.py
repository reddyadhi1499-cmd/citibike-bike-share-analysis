# Clean the raw Citi Bike trip file (Jersey City, December 2024).
#
# What this script does, in plain words:
#   1. Reads the raw CSV from data/raw
#   2. Removes duplicate rides and rides with bad times
#   3. Keeps only rides that start in December 2024
#   4. Marks very long rides (over 120 minutes) so we can leave them out of averages
#   5. Adds a few helpful columns (date, hour, day name)
#   6. Saves the clean file to data/processed

from pathlib import Path
import pandas as pd

# ---------- Settings (you can change these) ----------
first_day = "2024-12-01"        # first day we keep
day_after_last = "2025-01-01"   # the day after our last day (so we keep up to 31 Dec)
max_minutes = 120               # rides longer than this are marked as outliers

# ---------- Folders ----------
project_folder = Path(__file__).resolve().parent.parent
raw_folder = project_folder / "data" / "raw"
output_folder = project_folder / "data" / "processed"
output_folder.mkdir(parents=True, exist_ok=True)

# ---------- Step 1: find and read the raw file ----------
# Mac computers sometimes create hidden files that start with "._", so we skip those.
files = [f for f in raw_folder.glob("*.csv") if not f.name.startswith("._")]
if len(files) == 0:
    raise FileNotFoundError("No CSV file found in " + str(raw_folder))

raw_file = files[0]
for f in files:
    if "JC-202412" in f.name:
        raw_file = f

print("Reading:", raw_file.name)
df = pd.read_csv(raw_file, low_memory=False)
start_rows = len(df)
print("Rows in raw file:", start_rows)

# ---------- Step 2: remove duplicate rides ----------
df = df.drop_duplicates(subset=["ride_id"])
print("Duplicate rides removed:", start_rows - len(df))

# ---------- Step 3: tidy the text columns (remove extra spaces) ----------
text_columns = [
    "ride_id", "rideable_type",
    "start_station_name", "start_station_id",
    "end_station_name", "end_station_id",
    "member_casual",
]
for column in text_columns:
    df[column] = df[column].astype("string").str.strip()

# ---------- Step 4: turn the time text into real dates and times ----------
df["started_at"] = pd.to_datetime(df["started_at"], errors="coerce")
df["ended_at"] = pd.to_datetime(df["ended_at"], errors="coerce")

# ---------- Step 5: work out how long each ride took, in minutes ----------
df["ride_duration_minutes"] = (df["ended_at"] - df["started_at"]).dt.total_seconds() / 60

# ---------- Step 6: remove rides with missing times or a duration of 0 or less ----------
rows_before = len(df)
df = df.dropna(subset=["ride_id", "started_at", "ended_at"])
df = df[df["ride_duration_minutes"] > 0].copy()
print("Rides removed for bad times:", rows_before - len(df))

# ---------- Step 7: keep only rides that start in December 2024 ----------
rows_before = len(df)
df = df[(df["started_at"] >= first_day) & (df["started_at"] < day_after_last)].copy()
print("Rides removed because they are outside December:", rows_before - len(df))

# ---------- Step 8: mark very long rides (we keep them, but flag them) ----------
# 1 means "outlier" (longer than 120 minutes), 0 means a normal ride.
df["is_outlier"] = (df["ride_duration_minutes"] > max_minutes).astype(int)
print("Rides marked as outliers:", df["is_outlier"].sum())

# ---------- Step 9: add helpful columns ----------
df["ride_date"] = df["started_at"].dt.date
df["start_hour"] = df["started_at"].dt.hour
df["day_of_week"] = df["started_at"].dt.day_name()

# ---------- Step 10: check what is still missing ----------
# Some rides have no end station. We keep them on purpose.
print("\nMissing values left in the data:")
missing = df.isnull().sum()
print(missing[missing > 0])

# ---------- Step 11: save the clean file ----------
output_file = output_folder / "citibike_trips_cleaned.csv"
df.to_csv(output_file, index=False, encoding="utf-8-sig")

print("\nDone. Rows in clean file:", len(df))
print("Saved to:", output_file)
