#include <iostream> // iostream for output
#include <vector> // vector for vectors
#include <string> // string handling
#include <algorithm> // for sorting for merge join
#include <omp.h> // omp for parallel CPU running
#include <fstream> // for data parsing stuff
#include <sstream> //for data parsing
#include "FileParser.h" // file parser file
#include "DataStructs.h" // data structs being used

#define rows 10000 // number of rows defined

namespace {
    // readCSV - Takes CSV filename argument and returns a table of lines (as strings)
    std::vector<std::vector<std::string>> readCSV(std::string filename){
        std::ifstream file;
        file.open(filename, std::ios::in);

        std::vector<std::vector<std::string>> table;
        std::vector<std::string> row;
        std::string line, word;

        while (std::getline(file, line))
        {
            row.clear();
            std::stringstream s(line);
            while (std::getline(s, word, ','))
            {
                row.push_back(word);
            }
            table.push_back(row);
        }
        file.close();

        return table;
    }
}

// getCustomerData - Parses "CustomerData.csv" and returns a vector of Customer structs
std::vector<Customer> getCustomerData(){
    std::vector<std::vector<std::string>> table = readCSV("CustomerData.csv");
    std::vector<std::string> row;
    std::vector<Customer> data;
    Customer temp;

    for (int i = 1; i < table.size(); i++){ //skips first line (label)
        row.clear();
        row = table[i];
        temp.id = std::stoi(row[0]);
        temp.name = row[1];
        data.push_back(temp);
    }
    return data;
}; 

// getOrderData - Parses "OrderData.csv" and returns a vector of Order structs
std::vector<Order> getOrderData(){
    std::vector<std::vector<std::string>> table = readCSV("OrderData.csv");
    std::vector<std::string> row;
    std::vector<Order> data;
    Order temp;

    for (int i = 1; i < table.size(); i++){ //skips first line (label)
        row.clear();
        row = table[i];
        temp.order_id = std::stoi(row[0]);
        temp.customer_id = std::stoi(row[1]);
        temp.amount = std::stod(row[2]);
        data.push_back(temp);
    }
    return data;
};

/*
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
*/

std::vector<JoinedRow> nestedLoopJoinParallel(const std::vector<Customer>& outer_customers, const std::vector<Order>& inner_orders, int numberThreads){
    // loop through both customer and order and if we find a match of id in 
    // customer and customer id in order then we push on the back of results
    // the id and name from customer and order id and amount from order
    std::vector<JoinedRow> results; // results vector

    omp_set_num_threads(numberThreads); // set the number of threads

    #pragma omp parallel 
    { // parallel loop

        std::vector<JoinedRow> local_results; // have to have a local incase some cores/threads are faster then others for race conditions

        #pragma omp for schedule(dynamic)// omp on these for loops
        for (std::size_t i = 0; i < outer_customers.size(); ++i){ //loop through from i through outer customers 
            const auto& customer = outer_customers[i]; // set customer to equal outer customers at i
            for (const auto& order : inner_orders){ // loop through from order through inner orders
                if (customer.id == order.customer_id){
                    local_results.push_back({
                        customer.id,
                        customer.name,
                        order.order_id,
                        order.amount
                    });
                } // if
            } // inner for
        } // outer for

        #pragma omp critical // can only be run by one thread
        results.insert(results.end(), local_results.begin(), local_results.end());
    } // omp parallel

    return results; // return results

}

std::vector<JoinedRow> mergeJoinParallel(std::vector<Customer> customers, std::vector<Order> orders, int numberThreads){

    omp_set_num_threads(numberThreads); // set number of threads

    // We sort on ID on both the customer and orders vectors
    std::sort(customers.begin(), customers.end(), [](const Customer& a, const Customer& b){ 
        return a.id < b.id;
    });

    std::sort(orders.begin(), orders.end(), [](const Order& a, const Order& b)
    {
        return a.customer_id < b.customer_id;
    });

    // make a results vector of the joined row struct and two variables for keeping track of what row we are checking
    std::vector<JoinedRow> results;
    std::size_t i = 0;
    std::size_t j = 0;

    #pragma omp parallel
    { // parallel part
        while (i < customers.size() && j < orders.size()){
            if (customers[i].id < orders[j].customer_id){ // if they don't match increment i should be ordered so less then
                ++i;
            }
            else if(customers[i].id > orders[j].customer_id){ // if they don't match incrment j should be ordered so greater then
                ++j;
            }
            else{ // otherwise they match
                const int key = customers[i].id; // get the ID key they match on 

                // loop through customers to get to the next entry that doesn't match so we have all fields for pushing to results
                std::size_t i_end = i; 
                while (i_end < customers.size() && customers[i_end].id == key){
                    ++i_end;
                }

                // loop through orders to get to the next entry that doesn't match so we can have all the fields for pushing to results
                std::size_t j_end = j;
                while (j_end < orders.size() && orders[j_end].customer_id == key){
                    ++j_end;
                }

                const std::size_t left_count = i_end - i; // left count for parallel for loop tracking



                    std::vector<JoinedRow> local_results; // local results for race condition protection

                    #pragma omp for // parallel on the for loops
                    // loop through both tables to pull the ID, name, orderID, and Amount for the results vector
                    for(std::size_t offset = 0; offset < left_count; ++offset){
                        const auto& cust = customers[i + offset];
                        for (std::size_t oj = j; oj < j_end; ++oj){
                            local_results.push_back({
                                cust.id,
                                cust.name,
                                orders[oj].order_id,
                                orders[oj].amount
                            });
                        }// inner for
                    } // outer for

                    #pragma omp critical // only one thread adds results for race condition protection
                    results.insert(results.end(), local_results.begin(), local_results.end());

                i = i_end; // increment to the next entry
                j = j_end; // increment to the next entry
            
            } // else
        } // end of while
    } // end of parallel

    return results; // return results
} // end of function


// Main function
int main(int argc, char *argv[]){

    int numberThreads; // number of threads to run

    if(argc >= 2){
        numberThreads = std::stoi(argv[1]);
    }
    else{
        numberThreads = 4; // default threads
    }

    std::vector<Customer> customers = getCustomerData();
    std::vector<Order> orders = getOrderData();

    /*
    // customers struct vector that is like a customers table
    std::vector<Customer> customers = {

        {1, "Alice"},
        {2, "Bob"},
        {3, "Charlie"}
    };

    // order struct vector that is like an orders table
    std::vector<Order> orders = {
        {101, 1, 49.99},
        {102, 2, 19.50},
        {103, 1, 120.00},
        {104, 4, 75.00}
    };

    */

    // call the joins here
    double Start_time = omp_get_wtime();
    auto joined = nestedLoopJoinParallel(customers, orders, numberThreads);
    //auto joined = mergeJoinParallel(std::move(customers), std::move(orders), numberThreads);
    double End_time = omp_get_wtime();

    double total_time = (End_time - Start_time) * 1000;

    // print results of joined vector
    for (const auto& row : joined) {
        std::cout << "Customer: " << row.customer_name << " (ID " << row.customer_id << ")" << " | Order # " << row.order_id << " | $" << row.amount << std::endl;
    }

    std::cout << "Time to complete the Parallel program was: " << total_time << " Milliseconds with this many threads running: " << numberThreads << std::endl;

    return 0; // return 0



}