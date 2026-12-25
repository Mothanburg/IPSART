function fails(f)
    try
        value = f(); %#ok<NASGU>
    catch
        return
    end
    error('Expected an exception.');
end
