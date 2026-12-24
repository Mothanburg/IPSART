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
ipsart::Metrics run(ipsart::Job job, const mxArray *in, mxArray *out) {
  std::span<const T> x(static_cast<const T *>(mxGetData(in)),
                       mxGetNumberOfElements(in));
  std::span<T> y(static_cast<T *>(mxGetData(out)), job.outputSize());
#ifdef IPSART_VULKAN
  return ipsart::vulkan(job, x, y);
#else
  return ipsart::cpu(job, x, y);
#endif
}
} // namespace

void mexFunction(int nlhs, mxArray **plhs, int nrhs, const mxArray **prhs) {
  try {
    if (nrhs != 4 || nlhs < 1 || nlhs > 2)
      throw std::invalid_argument(
          "Expected [output,metrics] = backend(planes,lee,a,b)");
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
    if (args[0] > 1)
      throw std::invalid_argument("Unknown operation");
    auto d = mxGetDimensions(in);
    ipsart::Job job{integer(d[0]),
                    integer(d[1]),
                    mxGetNumberOfDimensions(in) == 3 ? integer(d[2]) : 1u,
                    args[0] == 1,
                    args[1],
                    args[2]};
    job.check(mxGetNumberOfElements(in));
    mwSize dims[] = {job.rows(), job.cols(), job.planes};
    plhs[0] = mxCreateNumericArray(3, dims, mxGetClassID(in), mxREAL);
    auto stats = mxIsSingle(in) ? run<float>(job, in, plhs[0])
                                : run<double>(job, in, plhs[0]);
    if (nlhs == 2) {
      plhs[1] = mxCreateDoubleMatrix(1, 3, mxREAL);
      auto data = static_cast<double *>(mxGetData(plhs[1]));
      data[0] = stats.transferSeconds;
      data[1] = static_cast<double>(stats.deviceBytes);
      data[2] = static_cast<double>(stats.transferBytes);
    }
  } catch (const std::exception &e) {
    mexErrMsgIdAndTxt("ipsart:Native", "%s", e.what());
  } catch (...) {
    mexErrMsgIdAndTxt("ipsart:Native", "Unknown native exception");
  }
}
