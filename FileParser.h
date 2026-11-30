/************* FILEPARSER **************
    Provides 2 public functions
    (getCustomerData and getOrderData)
    that read CSVs from the main dir,
    parses them, and returns a vector
    of the relevant struct.
***************************************/

#pragma once

#include "DataStructs.h"
#include <string>
#include <vector>

// getCustomerData:
//    Returns a vector of Customer structs from "CustomerData.csv"
std::vector<Customer> getCustomerData();

// getOrderData:
//    Returns a vector of Order structs from "OrderData.csv"
std::vector<Order> getOrderData();