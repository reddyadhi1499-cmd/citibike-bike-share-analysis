
from pathlib import Path
import pandas as pd

project_dir = Path(__file__).resolve().parent.parent
raw_dir = project_dir / "data" / "raw"

csv_files = [
    file for file in raw_dir.glob("*.csv")
    if not file.name.startswith("._")
]

for file in csv_files:
    print("\nFile:", file.name)

    df = pd.read_csv(file, encoding="latin1", nrows=10000)

    print("\nColumn names:")
    print(df.columns.tolist())

    print("\nData types:")
    print(df.dtypes)

    print("\nMissing values:")
    print(df.isnull().sum())

    print("\nDuplicate rows in these 10,000 rows:")
    print(df.duplicated().sum())

    print("\nFirst 5 rows:")
    print(df.head().to_string(index=False))