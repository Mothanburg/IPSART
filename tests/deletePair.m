function deletePair(file)
    delete(file);
    delete([file '.hdr']);
end
