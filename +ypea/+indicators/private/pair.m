function [points, front] = pair(points, front)
front = as_set(front, "front");
if isempty(front)
    error("ypea:indicator", "the reference front is empty");
end
points = as_set(points, "points", size(front, 2));
end
