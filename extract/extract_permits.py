import os
import time
import requests
import pandas as pd
from dotenv import load_dotenv

load_dotenv()

BASE_URL = "https://data.calgary.ca/resource/c2es-76ed.json"
APP_TOKEN = os.getenv("SOCRATA_APP_TOKEN")
START_DATE = "2015-01-01"
PAGE_SIZE = 50000

COLUMNS = [
  "permitnum", "statuscurrent", "applieddate", "issueddate", "completeddate",
    "permittype", "permittypemapped", "permitclass", "permitclassgroup",
    "permitclassmapped", "workclass", "workclassgroup", "workclassmapped",
    "description", "applicantname", "contractorname", "housingunits",
    "estprojectcost", "totalsqft", "communitycode", "communityname",
    "latitude", "longitude", "locationcount",
]

WHERE = f"applieddate >= '{START_DATE}T00:00:00'"
HEADER = {"X-APP-TOKEN": APP_TOKEN} if APP_TOKEN else {}

def get_expected_count():
  r= requests.get(BASE_URL, params={"$select": "count(*)", "$where": WHERE},
                  headers=HEADER, timeout=120)
  r.raise_for_status()
  return int(r.json()[0]["count"])

def fetch_page(offset):
  params = {
    "$select": ",".join(COLUMNS),
    "$where": WHERE,
    "$order": "permitnum", # stable order so paging doesn't skip or repeat rows
    "$limit": PAGE_SIZE,
    "$offset": offset,
  }
  r = requests.get(BASE_URL, params=params, headers=HEADER, timeout=180)
  r.raise_for_status()
  return r.json()

def main():
  expected = get_expected_count()
  print(f"API says {expected} rows since {START_DATE}")

  rows, offset = [], 0
  while True:
    page = fetch_page(offset)
    if not page:
      break
    rows.extend(page)
    print(f"fetched {len(rows)} rows")
    offset += PAGE_SIZE
    time.sleep(0.5)

  df = pd.DataFrame(rows, columns=COLUMNS)
  os.makedirs("data/raw", exist_ok=True)
  df.to_csv("data/raw/building_permits.csv", index=False)

  print(f"Saved {len(df)} rows. Expected {expected}. Match: {len(df) == expected}")


if __name__ == "__main__":
  main()