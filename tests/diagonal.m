function m = diagonal(d)
    m = ipsart.polsar.T3(reshape(diag(d), 1, 1, 3, 3));
end
