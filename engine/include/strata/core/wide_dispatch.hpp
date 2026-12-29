#include "strata/core/runtime_option.hpp"
#pragma once
#include <cstdint>
#include <cstdlib>
#if defined(STRATA_RTX30_CUDA)
#include <cuda_runtime_api.h>
#endif

namespace strata::core {
inline bool wide_dispatch() {
#if defined(STRATA_RTX30_CUDA)
    static const bool requested = [] {
        char option_value[32]{};
        const char* v = strata::core::runtime_option("STRATA_WIDE_DISPATCH", option_value);
        return v && v[0] == '1';
    }();
    if (!requested) return false;
    int device = -1;
    if (cudaGetDevice(&device) != cudaSuccess || device < 0) return false;
    static thread_local int last_device = -1;
    static thread_local bool enabled = false;
    if (device != last_device) {
        int major = 0, minor = 0;
        if (cudaDeviceGetAttribute(&major, cudaDevAttrComputeCapabilityMajor, device) != cudaSuccess ||
            cudaDeviceGetAttribute(&minor, cudaDevAttrComputeCapabilityMinor, device) != cudaSuccess) return false;
        enabled = major == 8 && minor == 6;
        last_device = device;
    }
    return enabled;
#else
    return false;
#endif
}
template<class... P>
inline bool wide_aligned(P... p) {
    return ((p != nullptr && (reinterpret_cast<std::uintptr_t>(p) & 15u) == 0) && ...);
}
}  // namespace strata::core
