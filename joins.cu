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

__global__ void nested_join(int* table1, int* table2, int* output, int customers, int orders){
    int tid = blockDim.x * blockIdx.x + threadIdx.x;
    int value = table1[tid];
    if(tid < customers){
    for(int i = 0; i < orders; i++){
        if(value == table2[i]){
            output[i] = tid;
        }
    }
  }
}

__global__ void nested_join_shared(int* table1, int* table2, int* output, int begin, int size){
    int tid = blockDim.x * blockIdx.x + threadIdx.x;
    extern __shared__  int tab2shared[];
    for(int i = threadIdx.x; i < size; i += blockDim.x){tab2shared[i] = table2[begin + i];}
    __syncthreads();
    if(tid < size){
    int value = table1[begin + tid];
    for(int i = 0; i < size; i++){
        if(value == tab2shared[i]){
            output[begin + tid] = begin + i;
        }
    }
  }
}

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
__global__ void merge_join_shared(int* table1, int* table2, int* out, int items, int begin, int end) {
    extern __shared__ int s[];
    int n = end- begin;

    int* s_tab1 = s; 
    int* s_tab2 = s + n;

    for(int i = threadIdx.x; i < n; i += blockDim.x){
        s_tab1[i] = table1[begin + i];
        s_tab2[i] = table2[begin + i];
    }
    __syncthreads();

    int t1end = n;
    int t2end = n;

    int tid = blockIdx.x * blockDim.x + threadIdx.x;
    int total = t1end + t2end;
    int d0 = tid * items;
    if (d0 >= total) return;
    int d1 = min(d0 + items, total);

    int i = merge_path(s_tab1, t1end, s_tab2, t2end, d0);
    int j = d0 - i;

    for (int k = d0; k < d1; k++) {
        if (i < t1end && (j >= t2end || s_tab1[i] <= s_tab2[j])) {
            i++;
        } else {
            out[begin + j] = (i > 0 && s_tab1[i-1] == s_tab2[j]) ? (i - 1 + begin) : -1;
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

std::vector<JoinedRow> mergeJoinSerial(std::vector<Customer> customers, std::vector<Order> orders){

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

            // loop through both tables to pull the ID, name, orderID, and Amount for the results vector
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

            i = i_end; // set I to I_end to continue going through the vector
            j = j_end; // set j to j_end to continue going through the vector
        }
    }

    return results; // return results
}


int main(int argc, char* argv[]){
    std::vector<Customer> customers = getCustomerData();
    std::vector<Order> orders = getOrderData();

    float temptime = 0;
    float totaltime = 0;
    cudaEvent_t start, stop;
    cudaEventCreate(&start);
    cudaEventCreate(&stop);

    cudaEventRecord(start);

    std::sort(customers.begin(), customers.end(), [](const Customer& a, const Customer& b){ 
        return a.id < b.id;
    });

    std::sort(orders.begin(), orders.end(), [](const Order& a, const Order& b)
    {
        return a.customer_id < b.customer_id;
    });

    cudaEventRecord(stop);
    cudaEventSynchronize(stop);
    cudaEventElapsedTime(&temptime, start, stop);

    printf("Temp Time: %.2f\n", temptime);

    totaltime += temptime;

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

    cudaEventRecord(start);

    cudaMemcpy(tab1, table1_ids.data(), size, cudaMemcpyHostToDevice);
    cudaMemcpy(tab2, table2_ids.data(), size, cudaMemcpyHostToDevice);

    //For the Non-Shared Memory ones
    int threads = 1024;
    int blocks = (threads + N - 1)/threads;
    
    int shared_threads = 1024;

    //For Nested Loop Join
    int shared_size = 10000;
    int times = N/10000;
    int shared_blocks = (shared_threads + shared_size - 1)/shared_threads;
    int begin = -1 *(shared_size);
    int end = 0;
    
    //For Merge
    int merge_shared_size = 5000;
    int merge_times = N/5000;
    int total_threads = (2 * merge_shared_size + 4 - 1) / 4;              // 2500
    int merge_blocks  = (total_threads + shared_threads - 1) / shared_threads;

    merge_join<<<blocks, threads>>>(tab1, N, tab2, M, output, 4);
    cudaDeviceSynchronize();

    //for(int i = 0; i < merge_times; i++){
        //int mergebegin = i * merge_shared_size;
        //int mergeend = mergebegin + merge_shared_size;
        //merge_join_shared<<<merge_blocks, shared_threads, (shared_size * sizeof(int))>>>(tab1, tab2, output, 4, mergebegin, mergeend);
    //}
    //cudaDeviceSynchronize();

    //nested_join<<<blocks, threads>>>(tab1, tab2, output, N, M);
    //cudaDeviceSynchronize();
    
    //for(int i = 0; i < times; i++){
        //begin += shared_size;
        //end   += shared_size; 
        //nested_join_shared<<<shared_blocks, shared_threads, shared_size * sizeof(int)>>>(tab1, tab2, output, begin, shared_size);
    //} 
    //cudaDeviceSynchronize();

    cudaMemcpy(outindex.data(), output, size, cudaMemcpyDeviceToHost);

    cudaEventRecord(stop);
    cudaEventSynchronize(stop);
    cudaEventElapsedTime(&temptime, start, stop);

    printf("Temp Time: %.2f\n", temptime);
    totaltime += temptime;

    printf("Execution Time: %.2f\n", totaltime);

    //for(int i = 0; i < outindex.size(); i++){
        //if(outindex[i] > -1){
            //printf("ID: %d\n", customers[outindex[i]].id);
            //std::cout << "Name: " << customers[outindex[i]].name << "\n";
            //printf("Order ID: %d\n", orders[i].order_id);
            //printf("Amount: %.2f\n", orders[i].amount);
            //printf("\n");
        //}
    //}

    std::vector<Customer> customers2 = customers;
    std::vector<Order> orders2 = orders;

    auto joined = mergeJoinSerial(std::move(customers2), std::move(orders2));
    int correct = 0;
    int wrong = 0;

    for(int i = 0; i < outindex.size(); i++){
        if(outindex[i] > -1){
        if(customers[outindex[i]].id != joined[i].customer_id){
            wrong += 1;
            correct = 1;
        }
    }
}
    if(correct == 0){printf("It was correct!\n");}
    else{printf("It was incorrect\n");}

    cudaFree(tab1);
    cudaFree(tab2);
    cudaFree(output);
    return 0;
}