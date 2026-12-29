// One warp pair plans up to 64 routes. The remaining threads publish the input
// only when at least one route needs the CPU. The id ring survives hit-only layers.
#include <cuda_runtime.h>

namespace {
using U64 = unsigned long long;
__global__ void plan_and_publish(const int* ids,int n,int k,const int* res,const unsigned char* base,
                       const U64* off,U64 stride,int* plan,int cap,const float* x,int nx,
                       float* host_x,int* host_ids,unsigned* seq,int ne,unsigned ring){
 __shared__ U64 masks[256];
 __shared__ int pack[64],low,high;
 int t=threadIdx.x;
 masks[t]=0;
 __syncthreads();
 int e=t<n?ids[t]:-1;
 int s=(unsigned)e<(unsigned)ne?res[e]:-1;
 if(t<n)host_ids[t]=e;
 if(s>=0)atomicOr(&masks[e],1ull<<t);
 int miss=__syncthreads_or(t<n && s<0);
 if(miss)for(int i=t;i<nx;i+=256)host_x[i]=x[i];
 // No CPU worker may consume a partially written activation.
 if(miss || t<n)__threadfence_system();
 if(t<64){
  U64 bits=s<0?0:masks[e];
  int leader=__ffsll(bits)-1;
  int a=(leader==t)?(1+(__popcll(bits)<<16)):0;
  int sum=a;
  #pragma unroll
  for(int d=1;d<32;d*=2){
   int z=__shfl_up_sync(~0u,sum,d);
   if((t&31)>=d)sum+=z;
  }
  if(t==31)low=sum;
  pack[t]=sum-a;
  if(t==63)high=sum;
 }
 __syncthreads();
 if(t==0)*reinterpret_cast<volatile unsigned*>(seq)=ring;
 int* starts=plan+4;
 int* index=starts+cap+1;
 int* row=index+cap;
 int po=(6+3*cap)&~1;
 U64* ptr=(U64*)(plan+po);
 // PCIe expert staging is disabled on this path. Reuse the otherwise idle
 // second pointer array to store one miss flag per route.
 if(t<n)plan[po+2*cap+t]=s<0;
 if(s>=0){
  U64 mask=masks[e];
  int first=__ffsll(mask)-1;
  int p=pack[first]+(first>=32?low:0);
  int pos=(p>>16)+__popcll(mask&((1ull<<t)-1));
  if(t==first){
   starts[p&65535]=p>>16;
   ptr[p&65535]=(U64)(base+(off?off[s]:stride*s));
  }
  index[pos]=t;row[pos]=t/k;
 }
 if(t==0){
  int all=high+low,g=all&65535,count=all>>16;
  starts[g]=plan[po+4*cap]=count;
  plan[0]=g;plan[1]=count;plan[2]=0;
 }
}
}  // namespace

extern "C" void dispatch_resident_rows(const int* ids,int n,int k,const int* res,int ne,const void* base,
                           const U64* off,long long stride,int* plan,long long cap,void* stream,
                           const float* x,int nx,float* host_x,int* host_ids,unsigned* seq,unsigned ring){
 plan_and_publish<<<1,256,0,(cudaStream_t)stream>>>(ids,n,k,res,(const unsigned char*)base,off,stride,plan,(int)cap,x,nx,host_x,host_ids,seq,ne,ring);
}

// The device plan stores one flag per route in the unused second pointer array.
// A layer without misses can advance without waiting for the CPU. The first
// layer joins the host unconditionally to keep input staging ordered.
namespace {
__global__ void collect_missing(const int* miss, const volatile unsigned* done, unsigned step,
                                float* parts, const float* host, int width) {
    const int r = blockIdx.x;
    const bool remote = miss[r] != 0;
    if (!threadIdx.x && (remote || (r == 0 && step == 1))) {
        while (*done < step) {
#if __CUDA_ARCH__ >= 700
            __nanosleep(32);
#endif
        }
        __threadfence_system();
    }
    __syncthreads();
    if (!remote) return;
    for (int i = threadIdx.x; i < width; i += blockDim.x) {
        parts[r * width + i] = host[r * width + i];
    }
}

// Host plans list resident destinations. Those rows have already been written
// directly to parts by the grouped kernels. Never overwrite a resident row.
__global__ void copy_nonresident(float4* parts, const float4* host, const int* dst, const int* count, int width) {
    const int r = blockIdx.x;
    __shared__ int copy;
    if (!threadIdx.x) {
        int cpu = 1;
        for (int j = 0; j < *count; ++j) cpu &= dst[j] != r;
        copy = cpu;
    }
    __syncthreads();
    if (copy) {
        for (int i = threadIdx.x; i < width; i += blockDim.x) parts[r * width + i] = host[r * width + i];
    }
}
}  // namespace

extern "C" void collect_mapped_rows(const int* plan, int cap, const unsigned* done, unsigned step,
                                    float* parts, const float* host, int n, int width, void* stream) {
    const int* miss = plan + ((6 + 3 * cap) & ~1) + 2 * cap;
    collect_missing<<<n, 256, 0, (cudaStream_t) stream>>>(miss, done, step, parts, host, width);
}

extern "C" void collect_host_plan(float* parts, const float* host, const int* dst, const int* count,
                                  int rows, int width, void* stream) {
    copy_nonresident<<<rows, 128, 0, (cudaStream_t) stream>>>(
        reinterpret_cast<float4*>(parts), reinterpret_cast<const float4*>(host), dst, count, width / 4);
}
