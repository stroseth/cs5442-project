import sys
import pandas as pd
import numpy as np
from faker import Faker

np.random.seed(42)
fake = Faker()
Faker.seed(42)

if len(sys.argv) != 2:
    print("Error: Incorrect number of arguments.\nUsage: python generate_sample_data.py <number_of_rows>\n")
    sys.exit(1)

try:
    rows = int(sys.argv[1])
except ValueErr:
    print(f"Error: '{sys.argv[1]})' is not an integer\n")
    sys.exit(1)

customer_data = {
    "CustomerID": range(1, rows + 1),
    "CustomerName": [fake.name() for _ in range(rows)]
}

order_data = {
    "OrderID": range(1, rows + 1),
    "CustomerID": np.random.permutation(range(1, rows + 1)),
    "Amount": np.round(np.random.uniform(9.99, 250.00, size=rows), 2),
}

cust_df = pd.DataFrame(customer_data)
order_df = pd.DataFrame(order_data)

cust_df.to_csv("CustomerData.csv", index=False)
order_df.to_csv("OrderData.csv", index=False)