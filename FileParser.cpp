#include "FileParser.h"
#include "DataStructs.h"

#include <string>
#include <vector>
#include <fstream>

namespace {
    std::vector<vector<string>> readCSV(std::string filename){
        fstream file;
        file.open(filename, ios::in);

        vector<string> table, row;
        std::string line, word, temp;

        while (file >> temp)
        {
            row.clear();
            getline(file, line);
            stringstream s(line);
            while (getline(s, word, ','))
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
    std::vector<vector<string>> table;

    table = readCSV("CustomerData.csv");

    for (int i = 0; i < table.size(); i++){
        
    }
}; 

std::vector<Order> getOrderData(){
    std::vector<vector<string>> table;

    table = readCSV("OrderData.csv");
};