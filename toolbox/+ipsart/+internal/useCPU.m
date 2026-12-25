function native = useCPU(backend)
    assert(any(strcmp(backend, {'matlab', 'cpu', 'auto'})), 'Expected matlab, cpu or auto.');
    available = exist('ipsart_cpu', 'file') == 3;
    if strcmp(backend, 'cpu') && ~available
        error('ipsart:Backend', 'Missing ipsart_cpu MEX.');
    end
    native = available && ~strcmp(backend, 'matlab');
end
