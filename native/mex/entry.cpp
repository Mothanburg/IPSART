#include "core/compute.hpp"
#include <cmath>
#include <exception>
#include <mex.h>
#include <mutex>

namespace {
uint32_t integer(double x) {
  if (!std::isfinite(x) || x < 0 || x > UINT32_MAX || std::floor(x) != x)
    throw std::invalid_argument("Expected uint32-compatible value");
  return static_cast<uint32_t>(x);
}

double scalar(const mxArray *a) {
  if (!mxIsDouble(a) || mxIsComplex(a) || mxIsSparse(a) ||
      mxGetNumberOfElements(a) != 1)
    throw std::invalid_argument("Invalid scalar parameter");
  return mxGetScalar(a);
}

#ifdef IPSART_VULKAN
void ensureCleanupRegistered() {
  static std::once_flag once;
  std::call_once(once, [] { mexAtExit([] { ipsart::shutdownVulkan(); }); });
}
#endif

template <ipsart::Sample T>
ipsart::Metrics runOp(ipsart::Op op, ipsart::Job job, const mxArray *in,
                      mxArray *out) {
  std::span<const T> x(static_cast<const T *>(mxGetData(in)),
                       mxGetNumberOfElements(in));
  std::span<T> y(static_cast<T *>(mxGetData(out)), mxGetNumberOfElements(out));
#ifdef IPSART_VULKAN
  (void)op;
  ensureCleanupRegistered();
  return ipsart::vulkan(job, x, y);
#else
  if (op == ipsart::Op::Cloude || op == ipsart::Op::Yamaguchi ||
      op == ipsart::Op::G4U) {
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
    uint32_t opCode = integer(scalar(prhs[1]));
    uint32_t paramA = integer(scalar(prhs[2]));
    double paramB = scalar(prhs[3]);
#ifdef IPSART_VULKAN
    if (opCode > 1)
#else
    if (opCode > 4)
#endif
      throw std::invalid_argument("Unknown operation");
    auto op = static_cast<ipsart::Op>(opCode);
    auto d = mxGetDimensions(in);
    uint32_t h = integer(static_cast<double>(d[0]));
    uint32_t w = integer(static_cast<double>(d[1]));
    uint32_t p = mxGetNumberOfDimensions(in) == 3
                     ? integer(static_cast<double>(d[2]))
                     : 1u;
    size_t count = mxGetNumberOfElements(in);

    ipsart::Job job{};
    job.height = h;
    job.width = w;
    job.planes = p;
    job.a = paramA;

    mwSize dims[3] = {h, w, p};
    if (op == ipsart::Op::Multilook) {
      job.lee = false;
      job.b = integer(paramB);
      job.check(count);
      dims[0] = job.rows();
      dims[1] = job.cols();
    } else if (op == ipsart::Op::RefinedLee) {
      job.lee = true;
      job.looks = paramB;
      job.check(count);
    } else {
      if (!h || !w || paramA < 2 || paramA > 4 || p != paramA * paramA ||
          uint64_t(h) * w > UINT32_MAX / p || uint64_t(h) * w * p != count)
        throw std::invalid_argument(
            "Invalid image or polarimetric dimension for decomposition");
      if (op != ipsart::Op::Cloude && paramA != 3)
        throw std::invalid_argument("Model decomposition requires T3 planes");
      dims[2] = op == ipsart::Op::Cloude ? 3 : 4;
    }

    plhs[0] = mxCreateNumericArray(3, dims, mxGetClassID(in), mxREAL);
    auto stats = mxIsSingle(in) ? runOp<float>(op, job, in, plhs[0])
                                : runOp<double>(op, job, in, plhs[0]);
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
