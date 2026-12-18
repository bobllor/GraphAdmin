import argparse
import pandas as pd
import json
from pathlib import Path

# TODO: temporary hardcoded file while writing a solution, replace with flags:
#   - raw: allow a string json
#   - file: file path to the csv file
#   - online: download the csv file from microsoft
#       - might be the best option for up-to-date
#       - can come with future complexities or issues if not careful!

csv = "entra-licensing-products.csv"
file_path = Path(__file__).parent / csv

df = pd.read_csv(file_path)

# TODO: replace later with flag for product name argument
# future flag supports will be:
#   - product: official product name
#   - skuname: the product sku name
product_name = "Exchange Online (Plan 1)"

# TODO: temporary hardcode, need flag for json file (--file)
file = Path(__file__).parent / "GraphAdmin" / "private" / "data" / "entra-licenses.json"
fbytes = file.read_bytes()

entra_licenses = json.loads(fbytes)

PRODUCT_DISPLAY_NAME = "Product_Display_Name" # display name of the product e.g. "Exchange Online (Plan 1)"
#PRODUCT_SKU_NAME = "String_Id" # product sku name, internal microsoft naming convention
PRODUCT_SKU_ID = "GUID" # product sku ID, this is NOT the plans but the parent product that holds the plans
PRODUCT_PLAN_NAME = "Service_Plans_Included_Friendly_Names" # the plan's product name e.g."To-Do (Plan 1)" 
PRODUCT_PLAN_SKU_ID = "Service_Plan_Id" # the plan's sku ID, this goes into the servicePlans of the json file

product_df = df.loc[df[PRODUCT_DISPLAY_NAME] == product_name]

# values of the keys used within the json file of the product name key
LICENSE_SKU_ID = "skuId"
LICENSE_PRODUCT_NAME = "productName"
LICENSE_SERVICE_PLANS = "servicePlans"

plans = {
    LICENSE_SERVICE_PLANS: {}
}

for i, row in product_df.iterrows():
    primary_product: str = row[PRODUCT_DISPLAY_NAME]
    if primary_product not in entra_licenses:
        plans[LICENSE_SKU_ID] = row[PRODUCT_SKU_ID]
        plans[LICENSE_PRODUCT_NAME] = row[PRODUCT_DISPLAY_NAME]
    else:
        plans = entra_licenses[primary_product]
    
    service_sku_id = row[PRODUCT_PLAN_SKU_ID]
    service_plan_name = row[PRODUCT_PLAN_NAME]

    plans[LICENSE_SERVICE_PLANS][service_plan_name] = service_sku_id

entra_licenses[plans[LICENSE_PRODUCT_NAME]] = plans

print(entra_licenses)