import json
import os
import sys
import requests

BASIS = "basis"
ADMIN = "admin"
ML = "ml"
NOSQL = "nosql"
SPARK = "spark"
CDH6 = "cdh6"
CDH7 = "cdh7"

def setInventoryVariables(inventoryID, variablesJson):
  url = "https://awx.exampleuser.de/api/v2/inventories/{}/variable_data/?format=json".format(inventoryID)
  response = requests.get(url=url, auth=('big-data-locale','big-data-locale'))
  data = response.json()
  with open(os.path.join(sys.path[0], variablesJson + ".json"), "r") as json_file:
    variablesDict = json.load(json_file) 
    for key in variablesDict:
      value = variablesDict[key]
      data[key] = value
#  requests.put(url, data=json.dumps(data), auth=('big-data-locale','big-data-locale'), headers={'content-type':'application/json'}) 

def modifyCdhInventory():
  # Get first Page with Inventories
  url = "https://awx.exampleuser.de/api/v2/inventories/?format=json" 
  response = requests.get(url=url, auth=('big-data-locale','big-data-locale'))
  data = response.json()
  while True:
    for result in data["results"]:
      if CDH6 in result["name"]:
        print(result["name"])
        setInventoryVariables(result["id"],BASIS)
        setInventoryVariables(result["id"],CDH6)
      if CDH7 in result["name"]:
        print(result["name"])
        setInventoryVariables(result["id"],BASIS)
        setInventoryVariables(result["id"],CDH7)
      if ADMIN in result["name"] and (CDH6 in result["name"] or CDH7 in result["name"]):
        print(result["name"])
        setInventoryVariables(result["id"],ADMIN)
      if ML in result["name"] and (CDH6 in result["name"] or CDH7 in result["name"]):
        print(result["name"])
        setInventoryVariables(result["id"],ML)
      if NOSQL in result["name"] and (CDH6 in result["name"] or CDH7 in result["name"]):
        print(result["name"])
        setInventoryVariables(result["id"],NOSQL)
      if SPARK in result["name"] and (CDH6 in result["name"] or CDH7 in result["name"]):
        print(result["name"])
        setInventoryVariables(result["id"],SPARK)
    if data["next"] == None:
       break
    # Get next Page with Inventories
    url= "https://awx.exampleuser.de" + data["next"]
    response = requests.get(url=url, auth=('big-data-locale','big-data-locale'))
    data = response.json()

modifyCdhInventory()