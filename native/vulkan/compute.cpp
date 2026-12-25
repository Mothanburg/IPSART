#include "core/compute.hpp"
#include "shader32.h"
#include "shader64.h"
#include <array>
#include <chrono>
#include <cstring>
#include <memory>
#include <mutex>
#include <vulkan/vulkan.hpp>

namespace ipsart {
namespace {
template <Sample T> struct PushConstants {
  uint32_t h, w, planes, lee, a, b;
  T looks;
};

static_assert(sizeof(PushConstants<float>) == 28);
static_assert(sizeof(PushConstants<double>) == 32);

struct Buffer {
  vk::UniqueDeviceMemory memory; // destroyed after buffer
  vk::UniqueBuffer buffer;
  vk::DeviceSize allocated{}, capacity{};

  Buffer(vk::Device device, vk::PhysicalDevice gpu, size_t bytes)
      : capacity(bytes) {
    buffer = device.createBufferUnique(
        {{}, bytes, vk::BufferUsageFlagBits::eStorageBuffer});
    auto requirements = device.getBufferMemoryRequirements(*buffer);
    auto props = gpu.getMemoryProperties();
    auto flags = vk::MemoryPropertyFlagBits::eHostVisible |
                 vk::MemoryPropertyFlagBits::eHostCoherent;
    for (uint32_t i = 0; i < props.memoryTypeCount; ++i) {
      if ((requirements.memoryTypeBits & (1u << i)) &&
          (props.memoryTypes[i].propertyFlags & flags) == flags) {
        allocated = requirements.size;
        memory = device.allocateMemoryUnique({allocated, i});
        device.bindBufferMemory(*buffer, *memory, 0);
        return;
      }
    }
    throw std::runtime_error("No coherent, host-visible Vulkan storage memory");
  }
};

struct Context {
  vk::UniqueInstance instance;
  vk::PhysicalDevice gpu;
  uint32_t family{};
  vk::UniqueDevice device;
  vk::UniqueDescriptorSetLayout layout;
  vk::UniquePipelineLayout pipelineLayout;
  vk::UniquePipeline pipeline;
  std::unique_ptr<Buffer> src, dst;
  vk::UniqueDescriptorPool descriptors;
  vk::DescriptorSet set;
  vk::UniqueCommandPool pool;
  vk::UniqueCommandBuffer command;
  bool fp64{};

  explicit Context(bool useFp64) : fp64(useFp64) {
    instance = vk::createInstanceUnique(vk::InstanceCreateInfo{});
    int best = -1;
    for (auto physical : instance->enumeratePhysicalDevices()) {
      if (fp64 && !physical.getFeatures().shaderFloat64)
        continue;
      auto props = physical.getProperties();
      int score = props.deviceType == vk::PhysicalDeviceType::eDiscreteGpu ? 2
                  : props.deviceType == vk::PhysicalDeviceType::eIntegratedGpu
                      ? 1
                      : 0;
      auto families = physical.getQueueFamilyProperties();
      for (uint32_t i = 0; i < families.size(); ++i) {
        if (score > best &&
            (families[i].queueFlags & vk::QueueFlagBits::eCompute)) {
          gpu = physical;
          family = i;
          best = score;
        }
      }
    }
    if (!gpu)
      throw std::runtime_error(fp64 ? "No Vulkan compute device supporting FP64"
                                    : "No Vulkan compute device");
    float priority = 1;
    vk::DeviceQueueCreateInfo queueInfo({}, family, 1, &priority);
    vk::PhysicalDeviceFeatures features;
    features.shaderFloat64 = fp64;
    vk::DeviceCreateInfo info;
    info.setQueueCreateInfos(queueInfo).setPEnabledFeatures(&features);
    device = gpu.createDeviceUnique(info);
    auto stage = vk::ShaderStageFlagBits::eCompute;
    auto storage = vk::DescriptorType::eStorageBuffer;
    std::array<vk::DescriptorSetLayoutBinding, 2> bindings{
        {{0, storage, 1, stage}, {1, storage, 1, stage}}};
    layout = device->createDescriptorSetLayoutUnique({{}, bindings});
    uint32_t pushSize = fp64 ? uint32_t(sizeof(PushConstants<double>))
                             : uint32_t(sizeof(PushConstants<float>));
    vk::PushConstantRange range(stage, 0, pushSize);
    pipelineLayout = device->createPipelineLayoutUnique({{}, *layout, range});
    vk::ShaderModuleCreateInfo code({},
                                    fp64 ? sizeof(shader64) : sizeof(shader32),
                                    fp64 ? shader64 : shader32);
    auto shader = device->createShaderModuleUnique(code);
    vk::ComputePipelineCreateInfo compute({}, {{}, stage, *shader, "main"},
                                          *pipelineLayout);
    pipeline = device->createComputePipelineUnique({}, compute).value;
    vk::DescriptorPoolSize size(storage, 2);
    descriptors = device->createDescriptorPoolUnique({{}, 1, size});
    set = device->allocateDescriptorSets({*descriptors, *layout}).front();
    pool = device->createCommandPoolUnique(
        {vk::CommandPoolCreateFlagBits::eResetCommandBuffer, family});
    auto commands = device->allocateCommandBuffersUnique(
        {*pool, vk::CommandBufferLevel::ePrimary, 1});
    command = std::move(commands.front());
  }

  template <Sample T>
  Metrics execute(Job j, std::span<const std::byte> x, std::span<std::byte> y) {
    auto limits = gpu.getProperties().limits;
    auto gx = (j.rows() + 7) / 8, gy = (j.cols() + 7) / 8,
         gz = j.lee ? 1u : j.planes;
    if (x.size() > limits.maxStorageBufferRange ||
        y.size() > limits.maxStorageBufferRange ||
        gx > limits.maxComputeWorkGroupCount[0] ||
        gy > limits.maxComputeWorkGroupCount[1] ||
        gz > limits.maxComputeWorkGroupCount[2])
      throw std::runtime_error(
          "Vulkan limits exceeded. Reduce tile or plane count.");
    auto cmd = *command;
    cmd.reset();
    if (!src || x.size() > src->capacity || y.size() > dst->capacity) {
      auto input = std::make_unique<Buffer>(
          *device, gpu, std::max(x.size(), src ? size_t(src->capacity) : 0));
      auto output = std::make_unique<Buffer>(
          *device, gpu, std::max(y.size(), dst ? size_t(dst->capacity) : 0));
      auto storage = vk::DescriptorType::eStorageBuffer;
      vk::DescriptorBufferInfo in(*input->buffer, 0, input->capacity),
          out(*output->buffer, 0, output->capacity);
      std::array<vk::WriteDescriptorSet, 2> writes{
          {{set, 0, 0, 1, storage, nullptr, &in},
           {set, 1, 0, 1, storage, nullptr, &out}}};
      device->updateDescriptorSets(writes, {});
      src = std::move(input);
      dst = std::move(output);
    }
    using Clock = std::chrono::steady_clock;
    auto start = Clock::now();
    std::memcpy(device->mapMemory(*src->memory, 0, x.size()), x.data(),
                x.size());
    device->unmapMemory(*src->memory);
    auto upload = Clock::now() - start;
    cmd.begin({vk::CommandBufferUsageFlagBits::eOneTimeSubmit});
    auto bind = vk::PipelineBindPoint::eCompute;
    cmd.bindPipeline(bind, *pipeline);
    cmd.bindDescriptorSets(bind, *pipelineLayout, 0, set, {});
    PushConstants<T> constants{j.height,
                               j.width,
                               j.planes,
                               uint32_t(j.lee),
                               j.a,
                               j.b,
                               static_cast<T>(j.looks)};
    cmd.pushConstants(*pipelineLayout, vk::ShaderStageFlagBits::eCompute, 0,
                      sizeof(constants), &constants);
    cmd.dispatch(gx, gy, gz);
    vk::MemoryBarrier barrier(vk::AccessFlagBits::eShaderWrite,
                              vk::AccessFlagBits::eHostRead);
    cmd.pipelineBarrier(vk::PipelineStageFlagBits::eComputeShader,
                        vk::PipelineStageFlagBits::eHost, {}, barrier, {}, {});
    cmd.end();
    auto queue = device->getQueue(family, 0);
    vk::SubmitInfo submit;
    submit.setCommandBuffers(cmd);
    queue.submit(submit);
    queue.waitIdle();
    start = Clock::now();
    std::memcpy(y.data(), device->mapMemory(*dst->memory, 0, y.size()),
                y.size());
    device->unmapMemory(*dst->memory);
    auto props = gpu.getProperties();
    return {
        std::chrono::duration<double>(upload + (Clock::now() - start)).count(),
        src->allocated + dst->allocated,
        x.size() + y.size(),
        props.deviceName.data(),
        props.driverVersion,
        props.deviceType == vk::PhysicalDeviceType::eDiscreteGpu ||
            props.deviceType == vk::PhysicalDeviceType::eIntegratedGpu};
  }
};

struct Registry {
  std::mutex mutex;
  std::unique_ptr<Context> fp32;
  std::unique_ptr<Context> fp64;
};

Registry &registry() {
  static Registry instance;
  return instance;
}
} // namespace

void shutdownVulkan() noexcept {
  try {
    auto &reg = registry();
    std::lock_guard lock(reg.mutex);
    reg.fp64.reset();
    reg.fp32.reset();
  } catch (...) {
  }
}

template <Sample T>
Metrics vulkan(Job j, std::span<const T> x, std::span<T> y) {
  j.check(x.size());
  if (y.size() != j.outputSize())
    throw std::invalid_argument("Output size mismatch");
  auto &reg = registry();
  std::lock_guard lock(reg.mutex);
  auto &slot = std::same_as<T, double> ? reg.fp64 : reg.fp32;
  if (!slot)
    slot = std::make_unique<Context>(std::same_as<T, double>);
  return slot->execute<T>(j, std::as_bytes(x), std::as_writable_bytes(y));
}

template Metrics vulkan<float>(Job, std::span<const float>, std::span<float>);
template Metrics vulkan<double>(Job, std::span<const double>,
                                std::span<double>);
} // namespace ipsart
