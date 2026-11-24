#pragma once
#include <string>

// struct of customer with ID and Name
struct Customer{
    int id;
    std::string name;
};

// Struct of order with order ID, customer ID, and Amount
struct Order {
    int order_id;
    int customer_id;
    double amount;
};

// Struct of JoinedRow which has the customer ID, Customer Name, Order id, and amount
// this is where the joined rows will go
struct JoinedRow {
    int customer_id;
    std::string customer_name;
    int order_id;
    double amount;
};