#include <cuda_runtime.h>
#include <vector>
#include <cuda.h>
#include <iostream>
#include <random>
#include <string>
using namespace std;

//Need to figure out how to gets the names in
__global__ void merge_join(int* table1, int* table2, int* output, int n){
    int tid = blockDim.x * blockIdx.x + threadIdx.x;
    for(int i = 0; i < n; i++){
        if(table1[tid] == table2[i]){
            output[tid] = table2[i];
            break;
        }

    }
}

__global__ void merge_join_shared(int* table1, int* table2, int* output, int n){
    int tid = blockDim.x * blockIdx.x + threadIdx.x;
    extern __shared__  int tab2shared[];
    for(int i = 0; i < n; i++){tab2shared[i] = table2[i];}

    for(int i = 0; i < n; i++){
        if(table1[tid] == tab2shared[i]){
            output[tid] = tab2shared[i];
            break;
        }

    }
}

int main(int argc, char* argv[]){
    int N = 4;

    std::vector<int> table1_ids(N);
    for(int i = 0; i < N; i++){table1_ids[i] = i;}

    std::vector<int> table2_ids(N);
    for(int i = 4; 0 < i; i--){table2_ids[i] = i;}

    std::vector<int> outindex(N);

    std::vector<std::string> table1_names(N);
    table1_names[0] = "Ethan";
    table1_names[1] = "Sara";
    table1_names[2] = "Bob";
    table1_names[3] = "Seum";

    std::vector<std::string> table2_profession(N);
    table2_profession[0] = "Surfer";
    table2_profession[1] = "Accountant";
    table2_profession[2] = "Faaaah";
    table2_profession[3] = "Ding-Dong";

    int *tab1, *tab2, *output;
    size_t size = sizeof(int) * N;

    cudaMalloc(&tab1, size);
    cudaMalloc(&tab2, size);
    cudaMalloc(&output, size);

    cudaMemcpy(tab1, table1_ids.data(), size, cudaMemcpyHostToDevice);
    cudaMemcpy(tab2, table2_ids.data(), size, cudaMemcpyHostToDevice);

    int threads = 4;
    int blocks = (threads + N - 1)/threads;

    merge_join<<<blocks, threads>>>(tab1, tab2, output, N);
    cudaDeviceSynchronize();

    cudaMemcpy(outindex.data(), output, size, cudaMemcpyDeviceToHost);

    for(int i = 0; i < N; i++){
        printf("ID: %d\n", tab1[i]);
        std::cout << "Name: " << table1_names[i] << "\n";
        std::cout << "Job: " << table2_profession[outindex[i]] << "\n";
    }

    cudaFree(tab1);
    cudaFree(tab2);
    cudaFree(output);
    return 0;
}