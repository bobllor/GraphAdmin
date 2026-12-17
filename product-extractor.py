import argparse
import pandas as pd
from pathlib import Path

# TODO: temporary hardcoded file, replace with flags:
#   - raw: allow a string json
#   - file: file path to the csv file
#   - online: download the csv file from microsoft
#       - might be the best option for up-to-date
#       - can come with future complexities or issues if not careful!
csv = "entra-licensing-products.csv"
file_path = Path(__file__).parent / csv

df = pd.read_csv(file_path)
PRODUCT_COLUMN = "Product_Display_Name"
product_name = "Exchange Online (Plan 1)"

print(df.loc[df[PRODUCT_COLUMN] == product_name])