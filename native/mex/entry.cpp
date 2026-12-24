#include "core/compute.hpp"
#include <cmath>
#include <exception>
#include <mex.h>

namespace {
uint32_t integer(double x) {
  if (!std::isfinite(x) || x < 0 || x > UINT32_MAX || std::floor(x) != x)
    throw std::invalid_argument("Expected uint32-compatible value");
  return static_cast<uint32_t>(x);
}

template <ipsart::Sample T>
ipsart::Metrics run(uint32_t op, ipsart::Job job, const mxArray *in,
                    mxArray *out) {
  std::span<const T> x(static_cast<const T *>(mxGetData(in)),
                       mxGetNumberOfElements(in));
  std::span<T> y(static_cast<T *>(mxGetData(out)), mxGetNumberOfElements(out));
#ifdef IPSART_VULKAN
  return ipsart::vulkan(job, x, y);
#else
  if (op >= 2) {
    ipsart::decompose(static_cast<ipsart::Model>(op), job.a, x, y);
    return {};
  }
  return ipsart::cpu(job, x, y);
#endif
}
} // namespace

void mexFunction(int nlhs, mxArray **plhs, int nrhs, const mxArray **prhs) {
  try {
    if (nrhs != 4 || nlhs < 1 || nlhs > 3)
      throw std::invalid_argument(
          "Expected [output,metrics,device] = backend(planes,operation,a,b)");
    auto in = prhs[0];
    if (mxIsSparse(in) || mxIsComplex(in) ||
        !(mxIsSingle(in) || mxIsDouble(in)) || mxGetNumberOfDimensions(in) > 3)
      throw std::invalid_argument(
          "Expected real dense single or double planes");
    uint32_t args[3];
    for (int i = 0; i < 3; ++i) {
      auto a = prhs[i + 1];
      if (!mxIsDouble(a) || mxIsComplex(a) || mxIsSparse(a) ||
          mxGetNumberOfElements(a) != 1)
        throw std::invalid_argument("Invalid scalar parameter");
      args[i] = integer(mxGetScalar(a));
    }
#ifdef IPSART_VULKAN
    if (args[0] > 1)
#else
    if (args[0] > 4)
#endif
      throw std::invalid_argument("Unknown operation");
    auto d = mxGetDimensions(in);
    ipsart::Job job{integer(d[0]),
                    integer(d[1]),
                    mxGetNumberOfDimensions(in) == 3 ? integer(d[2]) : 1u,
                    args[0] != 0,
                    args[1],
                    args[2]};
    job.check(mxGetNumberOfElements(in));
    mwSize dims[] = {job.rows(), job.cols(), job.planes};
    if (args[0] >= 2)
      dims[2] = args[0] == 2 ? 3 : 4;
    plhs[0] = mxCreateNumericArray(3, dims, mxGetClassID(in), mxREAL);
    auto stats = mxIsSingle(in) ? run<float>(args[0], job, in, plhs[0])
                                : run<double>(args[0], job, in, plhs[0]);
    if (nlhs >= 2) {
      plhs[1] = mxCreateDoubleMatrix(1, 5, mxREAL);
      auto data = static_cast<double *>(mxGetData(plhs[1]));
      data[0] = stats.transferSeconds;
      data[1] = static_cast<double>(stats.deviceBytes);
      data[2] = static_cast<double>(stats.transferBytes);
      data[3] = stats.driver;
      data[4] = stats.physical;
      if (nlhs == 3)
        plhs[2] = mxCreateString(stats.device.c_str());
    }
  } catch (const std::exception &e) {
    mexErrMsgIdAndTxt("ipsart:Native", "%s", e.what());
  } catch (...) {
    mexErrMsgIdAndTxt("ipsart:Native", "Unknown native exception");
  }
}
