function a = hub_allocation(hubs, alloc)
%HUB_ALLOCATION The hub node of every node: hubs(alloc), with each hub allocated to itself.
%   a = ypea.problems.hub_allocation(hubs, alloc). hubs is a row of p hub
%   nodes (1 to n), and alloc a row of n indices into hubs (1 to p). Both
%   may have one row per solution. For example
%   hub_allocation([4 2], [2 1 1 1 1]) is [2 2 4 4 4].
a = zeros(size(alloc));
for r = 1:size(alloc, 1)
    a(r, :) = hubs(r, alloc(r, :));
    a(r, hubs(r, :)) = hubs(r, :);  % a hub serves itself
end
end
