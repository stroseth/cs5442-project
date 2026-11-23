#include <cuda_runtime.h>
#include <vector>
#include <cuda.h>
#include <iostream>
#include <random>
#include <string>
using namespace std;

//Need to figure out how to gets the names in
__global__ void merge_join(int* table1, int* table2, int* output, int customers, int orders){
    int tid = blockDim.x * blockIdx.x + threadIdx.x;
    if(tid < customers){
    for(int i = 0; i < orders; i++){
        if(table1[tid] == table2[i]){
            output[i] = tid;
        }
    }
  }
}

__global__ void merge_join_shared(int* table1, int* table2, int* output, int customers, int orders){
    int tid = blockDim.x * blockIdx.x + threadIdx.x;
    extern __shared__  int tab2shared[];
    for(int i = 0; i < orders; i++){tab2shared[i] = table2[i];}

    if(tid < customers){
    for(int i = 0; i < orders; i++){
        if(table1[tid] == tab2shared[i]){
            output[i] = tid;
        }
    }
  }
}

int main(int argc, char* argv[]){

    struct Customer{
        int id;
        std::string name;
    };

    struct Order {
        int order_id;
        int customer_id;
        double amount;
    };

    std::vector<Customer> customers = {
        {1, "Alice"},
        {2, "Bob"},
        {3, "Charlie"}
    };

    std::vector<Order> orders = {
        {101, 1, 49.99},
        {103, 1, 120.00},
        {102, 2, 19.50},
        {104, 4, 75.00}
    };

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

    merge_join<<<blocks, threads>>>(tab1, tab2, output, N, M);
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