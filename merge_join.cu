#include <cuda_runtime.h>
#include <vector>
#include <cuda.h>
#include <iostream>
#include <random>
#include <string>
#include <algorithm>
#include "FileParser.h"
#include "DataStructs.h"
#include <string>
#include <vector>
#include <fstream>
#include <sstream>

__device__ int merge_path(int* table1, int N, int* table2, int M, int d) {
    int lo = max(0, d - N), hi = min(d, M);
    while (lo < hi) {
        int mid = (lo + hi) / 2;
        if (table1[mid] <= table2[d - mid - 1]) lo = mid + 1;
        else hi = mid;
    }
    return lo;
}

__global__ void merge_join(int* table1, int N, int* table2, int M, int* out, int items) {
    int tid = blockIdx.x * blockDim.x + threadIdx.x;
    int total = N + M;
    int d0 = tid * items;
    if (d0 >= total) return;
    int d1 = min(d0 + items, total);

    int i = merge_path(table1, N, table2, M, d0);
    int j = d0 - i;

    for (int k = d0; k < d1; k++) {
        if (i < N && (j >= M || table1[i] <= table2[j])) {
            i++;
        } else {
            out[j] = (i > 0 && table1[i-1] == table2[j]) ? i - 1 : -1;
            j++;
        }
    }
}
__global__ void merge_join_shared(int* table1, int N, int* table2, int M, int* out, int items, int tab1size, int tab2size) {

    extern __shared__ int s_tab1[];
    extern __shared__ int s_tab2[];
    for(int i = 0; i < tab1size; i++){s_tab1[i] = table1[i];}
    for(int i = 0; i < tab2size; i++){s_tab2[i] = table2[i];}

    int tid = blockIdx.x * blockDim.x + threadIdx.x;
    int total = N + M;
    int d0 = tid * items;
    if (d0 >= total) return;
    int d1 = min(d0 + items, total);

    int i = merge_path(table1, N, table2, M, d0);
    int j = d0 - i;

    for (int k = d0; k < d1; k++) {
        if (i < N && (j >= M || s_tab1[i] <= s_tab2[j])) {
            i++;
        } else {
            out[j] = (i > 0 && s_tab1[i-1] == s_tab2[j]) ? i - 1 : -1;
            j++;
        }
    }
}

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

int main(int argc, char* argv[]){

    std::vector<Customer> customers = getCustomerData();
    std::vector<Order> orders = getOrderData();

    std::sort(customers.begin(), customers.end(), [](const Customer& a, const Customer& b){ 
        return a.id < b.id;
    });

    std::sort(orders.begin(), orders.end(), [](const Order& a, const Order& b)
    {
        return a.customer_id < b.customer_id;
    });

    int N = customers.size();
    int M = orders.size();

    std::vector<int> table1_ids(customers.size());
    for(int i = 0; i < customers.size(); i++){
        table1_ids[i] = customers[i].id;
    }

    std::vector<int> table2_ids(orders.size());
    for(int i = 0; i < orders.size(); i++){
        table2_ids[i] = orders[i].customer_id;
    }

    std::vector<int> outindex(orders.size());
    for (int i = 0; i < outindex.size(); i++){
        outindex[i] = -1;
    }
    

    int *tab1, *tab2, *output;
    size_t size = sizeof(int) * N;

    cudaMalloc(&tab1, size);
    cudaMalloc(&tab2, size);
    cudaMalloc(&output, size);

    cudaMemcpy(tab1, table1_ids.data(), size, cudaMemcpyHostToDevice);
    cudaMemcpy(tab2, table2_ids.data(), size, cudaMemcpyHostToDevice);

    int threads = 1024;
    int blocks = (threads + N - 1)/threads;

    //merge_join<<<blocks, threads>>>(tab1, N, tab2, M, output, 4);
    //cudaDeviceSynchronize();

    merge_join_shared<<<blocks, threads, max(table1_ids.size(), table2_ids.size())>>>(tab1, N, tab2, M, output, 4, table1_ids.size(), table2_ids.size());
    cudaDeviceSynchronize();

    cudaMemcpy(outindex.data(), output, size, cudaMemcpyDeviceToHost);

    for(int i = 0; i < outindex.size(); i++){
        if(outindex[i] > -1){
            printf("ID: %d\n", customers[outindex[i]].id);
            std::cout << "Name: " << customers[outindex[i]].name << "\n";
            printf("Order ID: %d\n", orders[i].order_id);
            printf("Amount: %.2f\n", orders[i].amount);
            printf("\n");
        }
    }

    cudaFree(tab1);
    cudaFree(tab2);
    cudaFree(output);
    return 0;
}