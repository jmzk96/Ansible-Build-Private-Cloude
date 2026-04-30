# Changing AWX Inventories with a Python skript

The Skript changeAWXInventories, will add all Variables from the basis.json into every inventory which name containes CDH6 or CDH7. Also the variables from the CDH6.json or CDH7.json will be included depending on the name of the inventory. If the name of the inventory also contains admin, spark, ml or nosql the variables from the corresponding JSON File will be included. It is not important where the Skript is executed. All informations are collected from the url. The Programm was executed with Python 3.8.1. The Line with the put-request is commented out, because it changes many Inventories and should only be used if necessary.

