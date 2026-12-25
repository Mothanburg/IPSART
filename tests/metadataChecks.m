function metadataChecks()
    info = ipsart.capabilities();
    assert(strcmp(info.version, ipsart.version()) && info.matlab && info.vulkan.experimental);
    if info.cpu.installed
        assert(info.cpu.single.available && info.cpu.double.available);
    end
    if info.vulkan.installed
        assert(info.vulkan.single.available);
    end
end
