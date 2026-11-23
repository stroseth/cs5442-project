#include <iostream> // iostream for output
#include <vector> // vector for vectors
#include <string> // string handling
#include <algorithm> // for sorting for merge join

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

std::vector<JoinedRow> nestedLoopJoinSerial(const std::vector<Customer>& outer_customers, const std::vector<Order>& inner_orders){
    // loop through both customer and order and if we find a match of id in 
    // customer and customer id in order then we push on the back of results
    // the id and name from customer and order id and amount from order
    std::vector<JoinedRow> results;

    for (const auto& customer : outer_customers){ //loop through from customer through outer customers 
        for (const auto& order : inner_orders){ // loop through from order through inner orders
            if (customer.id == order.customer_id){
                results.push_back({
                    customer.id,
                    customer.name,
                    order.order_id,
                    order.amount
                });
            }
        }
    }

    return results;

}

std::vector<JoinedRow> mergeJoinSerial(std::vector<Customer> customers, std::vector<Order> orders){

    std::sort(customers.begin(), customers.end(), [](const Customer& a, const Customer& b){ 
        return a.id < b.id;
    });

    std::sort(orders.begin(), orders.end(), [](const Order& a, const Order& b)
    {
        return a.customer_id < b.customer_id;
    });

    std::vector<JoinedRow> results;
    std::size_t i = 0;
    std::size_t j = 0;

    while (i < customers.size() && j < orders.size()){
        if (customers[i].id < orders[j].customer_id){
            ++i;
        }
        else if(customers[i].id > orders[j].customer_id){
            ++j;
        }
        else{
            const int key = customers[i].id;

            std::size_t i_end = i;
            while (i_end < customers.size() && customers[i_end].id == key){
                ++i_end;
            }

            std::size_t j_end = j;
            while (j_end < orders.size() && orders[j_end].customer_id == key){
                ++j_end;
            }

            for(std::size_t ci = i; ci < i_end; ++ci){
                for (std::size_t oj = j; oj < j_end; ++oj){
                    results.push_back({
                        customers[ci].id,
                        customers[ci].name,
                        orders[oj].order_id,
                        orders[oj].amount
                    });
                }
            }

            i = i_end;
            j = j_end;
        }
    }

    return results;
}


// Main function
int main(int argc, char *argv[]){

    std::vector<Customer> customers = {

        {1, "Alice"},
        {2, "Bob"},
        {3, "Charlie"}
    };

    std::vector<Order> orders = {
        {101, 1, 49.99},
        {102, 2, 19.50},
        {103, 1, 120.00},
        {104, 4, 75.00}
    };

    //auto joined = nestedLoopJoinSerial(customers, orders);
    auto joined = mergeJoinSerial(std::move(customers), std::move(orders));

    for (const auto& row : joined) {
        std::cout << "Customer: " << row.customer_name << " (ID " << row.customer_id << ")" << " | Order # " << row.order_id << " | $" << row.amount << std::endl;
    }

    return 0;



}