#include <cuda_runtime.h>
#include <vector>
#include <cuda.h>
#include <iostream>
#include <random>
#include <string>
#include <algorithm>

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
__global__ void merge_join(int* table1, int N, int* table2, int M, int* out, int items, int tab1size, int tab2size) {

    __shared__ int s_tab1[tab1size];
    __shared__ int s_tab2[tab2size];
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

    merge_join<<<blocks, threads>>>(tab1, N, tab2, M, output, 4);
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