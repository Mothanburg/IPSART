#include "core/compute.hpp"
#include "shader32.h"
#include "shader64.h"
#include <array>
#include <chrono>
#include <cstring>
#include <mutex>
#include <vulkan/vulkan.hpp>

namespace ipsart {
namespace {
struct Buffer {
  vk::UniqueDeviceMemory memory; // destroyed after buffer
  vk::UniqueBuffer buffer;
  vk::DeviceSize allocated{};
  Buffer(vk::Device device, vk::PhysicalDevice gpu, size_t bytes) {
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
  std::mutex mutex;
  vk::UniqueInstance instance;
  vk::PhysicalDevice gpu;
  uint32_t family{};
  vk::UniqueDevice device;
  vk::UniqueDescriptorSetLayout layout;
  vk::UniquePipelineLayout pipelineLayout;
  vk::UniquePipeline pipeline;
  vk::UniqueCommandPool pool;

  explicit Context(bool fp64) {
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
    vk::PushConstantRange range(stage, 0, 6 * sizeof(uint32_t));
    pipelineLayout = device->createPipelineLayoutUnique({{}, *layout, range});
    vk::ShaderModuleCreateInfo code({},
                                    fp64 ? sizeof(shader64) : sizeof(shader32),
                                    fp64 ? shader64 : shader32);
    auto shader = device->createShaderModuleUnique(code);
    vk::ComputePipelineCreateInfo compute({}, {{}, stage, *shader, "main"},
                                          *pipelineLayout);
    pipeline = device->createComputePipelineUnique({}, compute).value;
    pool = device->createCommandPoolUnique(
        {vk::CommandPoolCreateFlagBits::eTransient, family});
  }

  Metrics execute(Job j, std::span<const std::byte> x, std::span<std::byte> y) {
    std::lock_guard lock(mutex);
    auto limits = gpu.getProperties().limits;
    auto gx = (j.rows() + 7) / 8, gy = (j.cols() + 7) / 8,
         gz = j.lee ? 1u : j.planes;
    if (x.size() > limits.maxStorageBufferRange ||
        gx > limits.maxComputeWorkGroupCount[0] ||
        gy > limits.maxComputeWorkGroupCount[1] ||
        gz > limits.maxComputeWorkGroupCount[2])
      throw std::runtime_error(
          "Vulkan limits exceeded. Reduce tile or plane count.");
    Buffer src(*device, gpu, x.size()), dst(*device, gpu, y.size());
    using Clock = std::chrono::steady_clock;
    auto start = Clock::now();
    std::memcpy(device->mapMemory(*src.memory, 0, x.size()), x.data(),
                x.size());
    device->unmapMemory(*src.memory);
    auto upload = Clock::now() - start;
    auto storage = vk::DescriptorType::eStorageBuffer;
    vk::DescriptorPoolSize size(storage, 2);
    auto descriptors = device->createDescriptorPoolUnique({{}, 1, size});
    auto set = device->allocateDescriptorSets({*descriptors, *layout}).front();
    vk::DescriptorBufferInfo in(*src.buffer, 0, x.size()),
        out(*dst.buffer, 0, y.size());
    std::array<vk::WriteDescriptorSet, 2> writes{
        {{set, 0, 0, 1, storage, nullptr, &in},
         {set, 1, 0, 1, storage, nullptr, &out}}};
    device->updateDescriptorSets(writes, {});
    auto commands = device->allocateCommandBuffersUnique(
        {*pool, vk::CommandBufferLevel::ePrimary, 1});
    auto cmd = *commands.front();
    cmd.begin({vk::CommandBufferUsageFlagBits::eOneTimeSubmit});
    auto bind = vk::PipelineBindPoint::eCompute;
    cmd.bindPipeline(bind, *pipeline);
    cmd.bindDescriptorSets(bind, *pipelineLayout, 0, set, {});
    uint32_t constants[] = {j.height, j.width, j.planes, j.lee, j.a, j.b};
    cmd.pushConstants(*pipelineLayout, vk::ShaderStageFlagBits::eCompute, 0,
                      sizeof(constants), constants);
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
    std::memcpy(y.data(), device->mapMemory(*dst.memory, 0, y.size()),
                y.size());
    device->unmapMemory(*dst.memory);
    return {
        std::chrono::duration<double>(upload + (Clock::now() - start)).count(),
        src.allocated + dst.allocated, x.size() + y.size()};
  }
};
} // namespace
template <Sample T>
Metrics vulkan(Job j, std::span<const T> x, std::span<T> y) {
  j.check(x.size());
  if (y.size() != j.outputSize())
    throw std::invalid_argument("Output size mismatch");
  static Context context(std::same_as<T, double>);
  return context.execute(j, std::as_bytes(x), std::as_writable_bytes(y));
}
template Metrics vulkan<float>(Job, std::span<const float>, std::span<float>);
template Metrics vulkan<double>(Job, std::span<const double>,
                                std::span<double>);
} // namespace ipsart
