#include "FileParser.h"
#include "DataStructs.h"

#include <string>
#include <vector>
#include <fstream>
#include <sstream>

namespace {
    std::vector<std::vector<string>> readCSV(std::string filename){
        std::fstream file;
        file.open(filename, std::ios::in);

        std::vector<std::vector<string>> table;
        std::vector<string> row;
        std::string line, word, temp;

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
    };
}

std::vector<Customer> getCustomerData(){
    std::vector<std::vector<std::string>> table;
    std::vector<std::string> row;
    std::vector<Customer> data;
    Customer temp;

    table = readCSV("CustomerData.csv");

    for (int i = 1; i < table.size(); i++){ //skips first line (label)
        row.clear();
        row = table[i];
        temp.id = std::stoi(row[0]);
        temp.name = row[1];
        data.push_back(temp);
    }
    return data;
}; 

std::vector<Order> getOrderData(){
    std::vector<std::vector<std::string>> table;
    std::vector<std::string> row;
    std::vector<Order> data;
    Order temp;

    table = readCSV("OrderData.csv");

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